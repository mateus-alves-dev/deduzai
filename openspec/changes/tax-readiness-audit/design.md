# Design

## Context

See [proposal.md](proposal.md) for motivation and scope. This design integrates a pre-filing **Tax Readiness Audit** (`tax-readiness-audit`) into DeduzAí's existing feature-first Clean Architecture (Flutter, Riverpod, Drift SQLite, Freezed, GoRouter).

Key existing codebase constraints observed during discovery:
- **Dual receipt storage**: `Expenses` (`lib/core/database/tables/expenses_table.dart`) has a legacy nullable `receiptPath` column (still read by `ExportService`), while `ExpenseService.createExpense` and `ExpenseService.attachReceipt` persist receipts in the `Receipts` table (`receipts.expenseId` -> `receipts.localPath`). Both sources must be checked to avoid false positives on existing or newly created expenses.
- **Annual summary composition**: `AnnualSummaryScreen` (`lib/features/annual_summary/presentation/screens/annual_summary_screen.dart`) watches `selectedYearProvider` and `annualSummaryProvider(year)`, rendering `_SummaryBody` (with `HeroSummaryHeader`, `DependentsSection`, `RefundSimulationCard`, `CategoryBreakdownBar`, and `CategorySummaryCard`) or `_EmptyState(year: year)` when `summary.isEmpty`.
- **Recurring expense model**: `RecurringExpenses` stores `nextDueDate`, `referenceDate`, `frequency`, `dayOfMonth`, `isActive`, and `deletedAt`. `RecurringExpenseService.computeNextDueDate(...)` already encapsulates cadence stepping (`semanal`, `quinzenal`, `mensal`, `anual`), and `showRecurringRegistrationSheet(context)` handles confirmation of overdue occurrences.
- **Search filter state**: `SearchNotifier` (`lib/features/search/presentation/providers/search_providers.dart`) manages a Freezed `SearchFilter` with `dateFrom`, `dateTo`, `categories`, and `receiptFilter` (`SearchReceiptFilter.withoutReceipt`), navigated via `/search`.
- **Routing**: `lib/app/router.dart` mounts `/summary` inside `ShellRoute`, while detail screens (`/expenses/:id`, `/search`, `/recurring`, `/recurring/:id`, `/settings/privacy`) push onto `_rootNavigatorKey` above the bottom navigation shell.

## Goals / Non-Goals

**Goals:**
- Implement a pure Dart, deterministic, I/O-free `TaxReadinessAuditService` that can be exhaustively unit-tested without Flutter bindings or real filesystems.
- Reactively recompute the audit report whenever expenses, receipts, recurring templates, or `selectedYearProvider` change.
- Reuse existing domain primitives (`DeductionCategory`, `RecurrenceFrequency`, `RecurringExpenseService.computeNextDueDate`, `SearchFilter`, `AppColors`, `AppSpacing`) with zero database schema migrations and zero new package dependencies.
- Provide a clear summary entry point ("Pronto para o IR?") in `AnnualSummaryScreen` and a dedicated full-screen audit checklist with one-tap remediation links.

**Non-Goals:**
- Online CNPJ validation (check-digit or Receita Federal API lookup) — offline presence check only.
- Automatic mutation (auto-deleting duplicates or auto-registering recurring expenses without explicit user action).
- Persisting user-dismissed/ignored audit warnings (e.g., "not a duplicate" allowlists) in SQLite; deferred to a future iteration if requested.
- Changing `SearchService`'s existing receipt-filter query semantics to perform filesystem checks.

## Decisions

### 1. Dedicated feature module under `lib/features/tax_readiness/`
Create a dedicated feature folder following the project's feature-first Clean Architecture (mirroring `lib/features/dependents/` and `lib/features/monthly_summary/`, both of which plug into `AnnualSummaryScreen`):
```
lib/features/tax_readiness/
├── domain/
│   ├── models/
│   │   └── tax_readiness_report.dart        # Freezed models for report & issue types
│   └── tax_readiness_audit_service.dart     # Pure Dart domain audit service
└── presentation/
    ├── providers/
    │   └── tax_readiness_providers.dart     # Reactive Riverpod providers + async file checks
    ├── screens/
    │   └── tax_readiness_audit_screen.dart  # Dedicated full-screen audit checklist
    └── widgets/
        └── tax_readiness_card.dart          # "Pronto para o IR?" summary card for AnnualSummaryScreen
```
- **Alternative considered**: Placing all files inside `lib/features/annual_summary/`. Rejected because tax readiness aggregates across `expenses`, `receipts`, `recurring_expenses`, and deep-links into `expense_entry`, `search`, and `recurring_expenses`; a standalone feature keeps `annual_summary` cohesive.

### 2. Pure Dart `TaxReadinessAuditService` with pre-resolved file existence
`TaxReadinessAuditService` remains strictly pure Dart (no `dart:io` dependency in the domain service):
```dart
TaxReadinessReport audit({
  required int fiscalYear,
  required List<Expense> expenses,
  required Map<String, List<String>> receiptPathsByExpenseId,
  required List<RecurringExpense> recurringTemplates,
  required bool Function(String path) fileExists,
  DateTime? asOf,
})
```
In the presentation/provider layer (`taxReadinessAuditProvider`), candidate receipt paths for the fiscal year's expenses are deduplicated and checked asynchronously via `File(path).exists()` (using `Future.wait`), producing a `Set<String> existingPaths` passed as `fileExists: existingPaths.contains`.
- **Rationale**: Keeps the domain service synchronous, pure, and trivially unit-testable with in-memory sets, while avoiding blocking `existsSync()` disk calls on the Flutter UI thread.
- **Alternative considered**: Calling `File(path).existsSync()` directly inside `TaxReadinessAuditService`. Rejected because synchronous disk I/O in a build/stream path can cause frame jank with large receipt collections and complicates unit testing.

### 3. Unified receipt check & new `ReceiptDao` stream
Add `Stream<Map<String, List<String>>> watchReceiptPathsByExpenseId()` to `lib/core/database/daos/receipt_dao.dart`, querying `(receipts.expenseId, receipts.localPath)` and grouping into a `Map<String, List<String>>`.
For each non-deleted expense in `fiscalYear`:
1. Gather candidate paths: all non-blank `localPath` entries from `receiptPathsByExpenseId[expense.id]`, plus `expense.receiptPath` if non-null and non-blank.
2. If candidate paths is empty -> emit `MissingReceiptIssue(expense: e, reason: MissingReceiptReason.noReceiptAttached)`.
3. Else if none of the candidate paths satisfies `fileExists(path)` -> emit `MissingReceiptIssue(expense: e, reason: MissingReceiptReason.fileMissingOnDisk)`.
4. Otherwise -> passes.
- **Alternative considered**: Checking only `expenses.receiptPath`. Rejected because `ExpenseService.createExpense` and `attachReceipt` store receipts exclusively in the `Receipts` table, which would falsely flag every expense created via the current app flows.

### 4. Saúde / Educação provider identification check
Applies strictly to expenses whose `DeductionCategory` parses to `DeductionCategory.saude` or `DeductionCategory.educacao`:
- `missingCnpj = expense.cnpj == null || expense.cnpj!.trim().isEmpty`
- `missingBeneficiario = expense.beneficiario == null || expense.beneficiario!.trim().isEmpty`
- If `missingCnpj || missingBeneficiario`, emit one `MissingProviderInfoIssue` containing `expense`, `missingCnpj`, and `missingBeneficiario`.
- All other `DeductionCategory` values (`pensaoAlimenticia`, `previdenciaPrivada`, `dependentes`, `previdenciaSocial`, `doacoesIncentivadas`, `livroCaixa`) are exempt.

### 5. Pending recurring occurrences within the fiscal year
Filter `recurringTemplates` to `deletedAt == null && isActive == true`.
Compute the evaluation window for `fiscalYear`:
- `yearStart = DateTime(fiscalYear, 1, 1)`
- `yearEnd = DateTime(fiscalYear, 12, 31, 23, 59, 59)`
- `asOfEnd = DateTime(evalDate.year, evalDate.month, evalDate.day, 23, 59, 59)`
- `cutoff = asOfEnd.isBefore(yearEnd) ? asOfEnd : yearEnd`
If `cutoff.isBefore(yearStart)` (future fiscal year), skip pending recurring checks.
Otherwise, for each active template, step `current` from `template.nextDueDate` via `RecurringExpenseService.computeNextDueDate(...)` until `current.isAfter(cutoff)` (with a 60-iteration safety cap per year to accommodate 52–53 weekly occurrences without risking infinite loops):
- Collect all due dates where `!current.isBefore(yearStart) && !current.isAfter(cutoff)`.
- If non-empty, emit `PendingRecurringIssue(template: template, dueDates: dueDates)`.
- **Alternative considered**: Querying `RecurringExpenseDao.watchDue(DateTime.now())` directly. Rejected because `watchDue` returns templates overdue as of today regardless of whether their due dates fall in the selected past/future `fiscalYear`, and does not count how many occurrences belong to that fiscal year.

### 6. Potential duplicate expense grouping
Group non-deleted expenses in `fiscalYear` by a composite value key:
`(date.year, date.month, date.day, amountInCents, category)`.
Any bucket with `length >= 2` is sorted (newest `createdAt` first) and emitted as a single `DuplicateExpenseGroup`.
- **Rationale**: Comparing `(year, month, day)` ignores time-of-day differences when users log the same expense twice at different hours. Grouping avoids N*(N-1)/2 redundant pairwise warnings when 3+ copies exist.

### 7. Readiness score formula
To produce an intuitive, deterministic `0..100` integer score where `score == 100` strictly iff there are zero issues:
- If `expenses.isEmpty && pendingRecurring.isEmpty`: mark `isEmpty = true`, `score = 100`, `totalIssues = 0` (neutral empty state).
- Otherwise compute check totals:
  - `receiptChecks = expenses.length`, `receiptFailed = missingReceipts.length`
  - `providerChecks = saudeEducacaoExpenses.length`, `providerFailed = missingProviderInfo.length`
  - `duplicateChecks = expenses.length`, `duplicateFailed = duplicateGroups.fold(0, (sum, g) => sum + (g.expenses.length - 1))`
  - `recurringChecks = activeTemplatesEligibleForYearCount` (active templates with `referenceDate.year <= fiscalYear`, floored at `pendingRecurring.length`), `recurringFailed = pendingRecurring.length`
  - `totalChecks = receiptChecks + providerChecks + duplicateChecks + recurringChecks`
  - `failedChecks = receiptFailed + providerFailed + duplicateFailed + recurringFailed`
  - `rawScore = (((totalChecks - failedChecks) / totalChecks) * 100).round().clamp(0, 100)`
  - If `failedChecks > 0 && rawScore == 100`, clamp `score = 99` so any remaining issue visibly prevents a misleading 100% badge.
- `totalIssues = missingReceipts.length + missingProviderInfo.length + pendingRecurring.length + duplicateGroups.length`.
- Color semantics using existing `AppColors`:
  - `100%` (ready): `AppColors.success` (`"Tudo pronto para o IR"`)
  - `70–99%`: `AppColors.warning` (`"Quase pronto"`)
  - `< 70%`: `AppColors.error` (`"Atenção necessária"`)

### 8. Navigation, deep links, and `AnnualSummaryScreen` integration
- **Summary card**: Render `TaxReadinessCard(fiscalYear: summary.fiscalYear)` in `AnnualSummaryScreen`'s `_SummaryBody` directly after `HeroSummaryHeader` so pre-filing readiness is immediately visible above the fold. When `summary.isEmpty`, still render `TaxReadinessCard` above `_EmptyState` if `pendingRecurring` is non-empty for `year`.
- **Dedicated detail route**: Add a child route under `/summary` in `lib/app/router.dart`:
  - Path: `/summary/audit` (`path: 'audit'`, `parentNavigatorKey: _rootNavigatorKey`), reading optional `year` query parameter (defaulting to `selectedYearProvider`).
  - **Alternative considered**: Modal bottom sheet only. Rejected because four grouped sections with expandable item lists and action buttons benefit from full-screen scrolling, an app bar (`"Pronto para o IR?"`), and clean back-stack return after pushing `/expenses/:id` or `/search`.
- **One-tap deep links**:
  - Flagged expense item (missing receipt, missing provider info, or duplicate item) -> `context.push('/expenses/${expense.id}')`.
  - Bulk `"Ver na busca"` button on missing receipts section -> add `void applyFilter(SearchFilter filter)` to `SearchNotifier` (`lib/features/search/presentation/providers/search_providers.dart`), invoke it with `SearchFilter(dateFrom: DateTime(year, 1, 1), dateTo: DateTime(year, 12, 31, 23, 59, 59), receiptFilter: SearchReceiptFilter.withoutReceipt)`, and call `context.push('/search')`.
  - Pending recurring section -> `"Registrar pendentes"` action invokes `showRecurringRegistrationSheet(context)`, and tapping an individual recurring template navigates to `context.push('/recurring/${template.id}')` (plus a secondary link to `/recurring` for full management).
- **Reactive updates**: `taxReadinessAuditProvider(int year)` combines streams from `expenseDaoProvider.watchByYear(year)`, `receiptDaoProvider.watchReceiptPathsByExpenseId()`, and `recurringExpenseDaoProvider.watchAll()`. Editing an expense, attaching a receipt, deleting a duplicate, or confirming a recurring expense automatically triggers Drift emissions and refreshes both `TaxReadinessAuditScreen` and `TaxReadinessCard`.

## Risks / Trade-offs

- **Broken-file receipts vs SearchScreen filter parity**: `SearchService.searchExpenses` checks `ReceiptDao.getExpenseIdsWithReceipts` (DB presence only) and does not inspect disk existence or legacy `expenses.receiptPath`. → **Mitigation**: `"Ver na busca"` filters expenses without DB receipts for the fiscal year, while every broken-file expense is individually clickable in `TaxReadinessAuditScreen` to open `/expenses/:id` directly.
- **Filesystem check latency on large years**: Checking disk existence for hundreds of receipts on every stream emission could add overhead. → **Mitigation**: Deduplicate paths per fiscal year and run `File(path).exists()` asynchronously via `Future.wait` in the Riverpod provider (off the synchronous build path); typical annual expense counts (tens to a few hundred) complete in a few milliseconds.
- **False-positive duplicate alerts on legitimate same-day expenses**: A taxpayer may legitimately pay two identical medical fees on the same day. → **Mitigation**: Present findings as non-destructive *"Possíveis duplicidades"* warnings with zero automatic deletion; users inspect each item and decide whether to keep or remove it.
- **Weekly recurring occurrence count vs `registerAllPending` 36-item cap**: `RecurringExpenseService.registerAllPending` caps at 36 iterations, whereas a full fiscal year has up to 53 weeks. → **Mitigation**: Use a 60-iteration per-year safety guard in `TaxReadinessAuditService` so weekly templates report accurate annual pending counts without risking infinite loops.
