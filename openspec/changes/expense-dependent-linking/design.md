# Design

## Context

See [proposal.md](proposal.md) for the IRPF motivation and scope.

Current codebase state relevant to this design:
- **Database (`AppDatabase`)**: Currently at `schemaVersion == 11`. `Expenses` (`expenses_table.dart`) and `RecurringExpenses` (`recurring_expenses_table.dart`) have no dependent reference. `Dependents` (`dependents_table.dart`) uses soft deletes (`deletedAt`). `DependentsDao` currently filters `deleted_at IS NULL` in all read methods.
- **Domain models**: `lib/core/domain/models/expense.dart` is a Freezed model; `lib/core/domain/models/annual_summary.dart` defines immutable plain-Dart `CategorySummary` and `AnnualSummary` value classes.
- **Summary computation**: `AnnualSummaryService` runs synchronously (`computeSync`) or in a background isolate via Flutter's `compute` (`computeAsync`). Lines 48–53 currently compute `caps[DeductionCategory.educacao] = baseCap * (1 + dependentCount)` and apply a single pooled clamp. `MonthlySummaryService` delegates monthly and YTD calculations to `AnnualSummaryService.computeSync`.
- **Exports**: `ExportService` builds CSV synchronously and PDF bytes in a background isolate via `compute(_buildPdfInIsolate, ...)`. CSV currently outputs 7 columns (`data,categoria,beneficiario,cnpj,valor,descricao,tem_comprovante`). PDF tables currently have 4 columns (`DATA`, `BENEFICIÁRIO / CNPJ`, `VALOR`, `COMP.`).
- **UI**: `ExpenseFormScreen` handles both standalone and new recurring expenses. `RecurringExpenseFormScreen` creates/edits templates. `ExpenseListTile` and `RecurringExpenseTile` render list rows. `CategorySummaryCard` renders annual category totals and cap bars. `DependentFormSheet` handles dependent creation, editing, and soft deletion.

## Goals / Non-Goals

**Goals:**
- Persist optional `dependentId` attribution on `Expenses` and `RecurringExpenses` via a non-destructive Drift v11 → v12 schema migration.
- Enforce strictly per-person IRPF education cap calculations in `AnnualSummaryService` (and transitively `MonthlySummaryService`) while keeping background-isolate execution fast and type-safe.
- Resolve names and preserve historical cap groups for soft-deleted dependents without polluting active dependent pickers.
- Keep `ExportService` and `AnnualSummaryService` signatures clean and ergonomic for unit tests and background isolates.
- Share a single reusable `DependentSelector` widget across expense and recurring forms.

**Non-Goals:**
- Changing how the fixed per-dependent IRPF deduction (`dependentCount × R$ 2.275,08`) determines dependent eligibility by fiscal year (e.g., filtering by dependent `createdAt`/`deletedAt`/`birthDate` per fiscal year). That remains a separate future enhancement.
- Adding CPF storage for dependents (LGPD minimization in `CLAUDE.md` explicitly avoids storing unnecessary CPFs).
- Adding dependent filtering to the `search` feature (`SearchFilter` / `FilterPanel`) or receipt gallery; search continues to work without breaking changes and can add a dependent filter in a follow-up change.
- Retroactive bulk-reassignment UI for pre-existing expenses (users can edit individual expenses to link them to a dependent).

## Decisions

### 1. Database Schema & Migration (v11 → v12)

Add a nullable `TextColumn get dependentId => text().nullable()();` column to both `Expenses` and `RecurringExpenses`.

In `AppDatabase.migration.onUpgrade` (`schemaVersion => 12`):
```dart
if (from < 12) {
  await m.addColumn(expenses, expenses.dependentId);
  await m.addColumn(recurringExpenses, recurringExpenses.dependentId);
  await customStatement(
    'CREATE INDEX IF NOT EXISTS idx_expenses_dependent_id '
    'ON expenses(dependent_id)',
  );
}
```

- **Why no `ON DELETE CASCADE` or `ON DELETE SET NULL`**: Dependents are soft-deleted (`deletedAt`), never hard-deleted in normal app flows. Using a plain nullable `TEXT` column (matching how `AppDatabase` handles `m.addColumn` in previous migrations v2–v7) avoids SQLite `ALTER TABLE` foreign-key constraint limitations on Android/iOS SQLite builds and guarantees historical `dependent_id` values are never silently nulled out.
- **Alternative considered**: Storing a denormalized `dependent_name` snapshot column on `expenses`. Rejected because renaming a dependent (e.g., fixing a typo) should automatically reflect in all linked expenses and exports, and soft-deleted `dependents` rows remain in SQLite permanently, so joining/looking up by `dependentId` is always authoritative.

### 2. Historical Name Resolution via `DependentsDao` & Riverpod Providers

Add to `DependentsDao`:
- `Future<List<Dependent>> getAllIncludingDeleted()` — selects all rows ordered by `name` without filtering `deletedAt`.
- `Stream<List<Dependent>> watchAllIncludingDeleted()` — reactive stream of all rows (active and soft-deleted).

Add to `ExpenseDao`:
- `Future<int> countByDependentId(String dependentId)` — counts non-deleted expenses (`deletedAt.isNull() & dependentId.equals(dependentId)`) to power the soft-delete confirmation warning in `DependentFormSheet`.

Add to `lib/features/dependents/presentation/providers/dependent_providers.dart`:
- `allDependentsMapProvider`: `StreamProvider<Map<String, Dependent>>` derived from `dependentsDao.watchAllIncludingDeleted()`, mapping `d.id -> d`.
  - Used by `ExpenseListTile`, `RecurringExpenseTile`, `ExpenseFormScreen` (to display a soft-deleted selection when editing), `AnnualSummaryProvider`, and `AnnualSummaryScreen` (when invoking exports).
  - Keeps tile rendering O(1) per row without issuing N+1 DAO queries per tile.
- Helper formatting convention (centralized in a small domain utility, e.g., `dependentDisplayLabel(Dependent? dep, {bool markDeleted = true})`):
  - `dependentId == null` → `'Titular'`
  - `dep != null && dep.deletedAt == null` → `dep.name`
  - `dep != null && dep.deletedAt != null` → `markDeleted ? '${dep.name} (removido)' : dep.name`
  - `dep == null` (defensive fallback for orphaned ID) → `'Dependente removido'`

### 3. Per-Person Education Cap Model & `AnnualSummaryService`

Introduce `PersonCapSummary` in `lib/core/domain/models/annual_summary.dart`:
```dart
class PersonCapSummary {
  const PersonCapSummary({
    required this.dependentId,
    required this.personName,
    required this.totalInCents,
    required this.deductibleInCents,
    required this.count,
    this.capInCents,
    this.surplusInCents,
    this.isDeleted = false,
  });
  // dependentId == null represents Titular
}
```
Add `final List<PersonCapSummary> personBreakdowns;` (default `const []`) to `CategorySummary`.

**Calculation rules in `AnnualSummaryService.computeSync`**:
- Signature:
  ```dart
  AnnualSummary computeSync(
    List<Expense> expenses,
    int fiscalYear, {
    int dependentCount = 0,
    Map<String, Dependent> dependentsById = const {},
  })
  ```
- Isolate tuple for `computeAsync`: `(List<Expense>, int, int, Map<String, Dependent>)`. Drift's generated `Dependent` data class contains only primitive/DateTime fields, so passing `Map<String, Dependent>` across Flutter's `compute` isolate is safe and avoids extra DTO mapping.
- For `DeductionCategory.educacao` (when `baseCap = DeductionCaps.capFor(DeductionCategory.educacao, fiscalYear)` is non-null):
  1. Group `categoryExpenses` by `expense.dependentId` (`String?` key: `null` for Titular, UUID for each dependent).
  2. Order person groups deterministically: Titular (`null`) first, then dependents sorted alphabetically by resolved display name (case-insensitive).
  3. For each person group:
     - `personTotal = sum(e.amountInCents)`
     - `personDeductible = personTotal.clamp(0, baseCap)`
     - `personSurplus = personTotal > baseCap ? personTotal - baseCap : null`
     - `dep = dependentId != null ? dependentsById[dependentId] : null`
     - `personName = dependentId == null ? 'Titular' : (dep?.name ?? 'Dependente removido')`
     - `isDeleted = dependentId != null && (dep == null || dep.deletedAt != null)`
  4. Aggregate category values:
     - `deductibleInCents = sum(personBreakdowns.deductibleInCents)`
     - `totalSurplus = sum(personBreakdowns.surplusInCents ?? 0)`
     - `surplusInCents = totalSurplus > 0 ? totalSurplus : null`
     - `capInCents = baseCap * personBreakdowns.length` (effective sum of individual caps for the people who actually incurred education expenses; equals `baseCap` when only one person has education expenses).
- **Why `capInCents = baseCap * personBreakdowns.length` instead of `baseCap * (1 + dependentCount)`**:
  - Dependents with R$ 0 education expenses do not contribute transferable cap room.
  - Meanwhile, each `PersonCapSummary.capInCents` holds the true individual `baseCap` (R$ 3.561,50), and `CategorySummary.surplusInCents` is strictly the sum of individual surpluses — so even if `rawTotal <= capInCents`, a person who individually exceeded `baseCap` produces a non-null `surplusInCents` and triggers the cap warning banner.
- **Alternative considered**: Putting education breakdowns on `AnnualSummary` directly instead of `CategorySummary`. Keeping `personBreakdowns` on `CategorySummary` keeps all category-level metrics co-located for `CategorySummaryCard`, `MonthlyBreakdownCard`, and `ExportService._buildCategorySections`, and scales naturally if Receita Federal introduces other per-person capped categories.
- **`MonthlySummaryService` consistency**: Update `monthlySummaryProvider` to pass `dependentsById` (from `allDependentsMapProvider` / `dependentsDao.getAllIncludingDeleted()`) to `MonthlySummaryService.computeMonthly(...)`, which forwards it to `AnnualSummaryService.computeSync(...)` for both monthly and YTD summaries.

### 4. Reusable `DependentSelector` Widget & Form Behavior

Create a focused widget (e.g., `lib/features/dependents/presentation/widgets/dependent_selector.dart`):
- Inputs: `String? selectedDependentId`, `ValueChanged<String?> onChanged`.
- Watches `dependentListProvider` (active dependents) and `allDependentsMapProvider` (to resolve a soft-deleted `selectedDependentId` if editing an older expense).
- Visibility rule:
  - If `activeDependents.isEmpty && selectedDependentId == null`, renders `SizedBox.shrink()` so users with no dependents experience zero extra form friction.
  - Otherwise renders a `DropdownButtonFormField<String?>` labeled `'Para quem é este gasto?'` with `Icons.person_outline` prefix icon:
    - First item: `value: null`, label `'Titular'`
    - Active dependents: `value: d.id`, label `'${d.name} (${Relationship.fromValue(d.relationship).label})'`
    - If `selectedDependentId != null` and not present in `activeDependents`: append a fallback item `value: selectedDependentId`, label `'${deletedDep.name} (removido)'` (or `'Dependente removido'`) so the form never crashes with a Dropdown assertion error and preserves the historical link unless the user explicitly changes it.
- Placement:
  - `ExpenseFormScreen`: right after `CategorySelector` (and suggestion label) so attribution is immediately visible after picking Saúde/Educação. Also forwarded when `_isRecurring == true` to `recurringService.createTemplate(...)`.
  - `RecurringExpenseFormScreen`: right after `CategorySelector`.
- `DependentFormSheet._confirmDelete`: Before showing the `AlertDialog`, query `ref.read(expenseDaoProvider).countByDependentId(widget.dependent!.id)`. If `count > 0`, include in the dialog text: `'Este dependente possui $count ${count == 1 ? 'gasto vinculado' : 'gastos vinculados'}. Os gastos históricos serão preservados no resumo de anos anteriores.'`

### 5. Export Service Updates (CSV & PDF)

Update `ExportService` methods with optional named parameter `Map<String, Dependent> dependentsById = const {}` (preserving backward compatibility for existing callers/tests):
- **CSV (`generateCsv`)**:
  - Updated header row: `['data', 'categoria', 'dependente', 'beneficiario', 'cnpj', 'valor', 'descricao', 'tem_comprovante']`.
  - For each expense, resolve `dependente`: `'Titular'` if `e.dependentId == null`, otherwise `dependentsById[e.dependentId!]?.name ?? 'Dependente removido'` (plain name without `(removido)` suffix or with it — plain name is cleaner in spreadsheets for accountants, since the person was a legitimate dependent in that tax year).
- **PDF (`generatePdf` / `buildPdfBytes`)**:
  - Update `_buildPdfInIsolate` tuple to `(AnnualSummary, List<Expense>, DateTime, PdfFontBundle, Map<String, Dependent>)`.
  - Expense table columns (5 columns, fitting comfortably within A4 printable width `595 - 80 = 515pt`):
    - `0`: `DATA` (`FixedColumnWidth(62)`)
    - `1`: `PESSOA` (`FixedColumnWidth(82)`) — `'Titular'` or resolved dependent name
    - `2`: `BENEFICIÁRIO / CNPJ` (`FlexColumnWidth()`)
    - `3`: `VALOR` (`FixedColumnWidth(76)`)
    - `4`: `COMP.` (`FixedColumnWidth(32)`)
  - In `_buildCategorySections`, when `categorySummary.personBreakdowns.isNotEmpty`, render a compact per-person cap breakdown block above/beside the category subtotal box listing each person's name, spent amount, individual cap (`Teto individual`), deductible amount, and surplus badge (if exceeded).

## Risks / Trade-offs

- **[Breaking existing pooled-cap tests]** → `test/features/annual_summary/domain/annual_summary_with_dependents_test.dart` explicitly tests the old `356150 * 3` pooled behavior (lines 82–129). Mitigation: Update those tests to reflect true IRPF per-person capping and add explicit regression tests proving unused cap does not transfer between people.
- **[Breaking CSV column order for downstream spreadsheet imports]** → Adding `dependente` as the 3rd column shifts subsequent column indices compared to prior exports. Mitigation: CSV exports include a header row (`data,categoria,dependente,...`), and this is a local user-generated IRPF report with no external automated consumers; the spec documents the exact column set.
- **[PDF narrow column wrapping for long dependent names]** → A fixed `82pt` `PESSOA` column could wrap long names across 2–3 lines. Mitigation: Use `8pt` font with soft wrapping (same vertical rhythm as `BENEFICIÁRIO / CNPJ`), which handles typical Portuguese first + last names in 1–2 lines cleanly.
- **[Isolate serialization when watching `allDependentsMapProvider`]** → Recomputing `annualSummaryProvider` on every change to expenses or dependents could trigger briefly before `allDependentsMapProvider` emits its initial value (yielding an empty map on the very first frame). Mitigation: In `annualSummaryProvider`, wait for or combine `allDependentsMapProvider` (or read `dependentsDao.watchAllIncludingDeleted()` / `.value` safely) so the summary only computes with loaded dependents or immediately recomputes once the stream emits.
- **[Codegen sync]** → Modifying Drift tables/DAOs and Freezed `Expense` requires regenerating `.g.dart` / `.freezed.dart` files. Mitigation: Include an explicit `dart run build_runner build --delete-conflicting-outputs` + `flutter analyze` + `flutter test` verification step in `tasks.md`.

## Migration Plan

1. Bump `AppDatabase.schemaVersion` from `11` to `12`.
2. Add `if (from < 12)` block in `onUpgrade` adding nullable `dependent_id` to `expenses` and `recurring_expenses` plus `idx_expenses_dependent_id`.
3. Existing user databases automatically upgrade in-place on next app launch; all existing rows receive `dependent_id = NULL` (`"Titular"`).
4. Write a Drift migration test using `AppDatabase.forTesting` (opening or migrating from v11 schema / verifying v12 fresh & upgraded inserts and queries) to guarantee zero data loss.
5. Rollback: If reverted prior to release, no destructive changes occurred to existing columns; downgrading is not supported by SQLite apps in production, so migration testing before release is mandatory.
