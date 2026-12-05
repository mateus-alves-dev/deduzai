# Design

## Context

See [proposal.md](proposal.md) for motivation and scope. Current technical constraints observed in the repository:

- **CI/CD**: Only `.github/workflows/deploy_android.yml` exists; it triggers on `push` to `main`, uses `ubuntu-latest`, `actions/checkout@v6`, `subosito/flutter-action@v2` (`channel: stable`, `cache: true`), `actions/cache@v5`, and `FORCE_JAVASCRIPT_ACTIONS_TO_NODE24: true`, and builds/uploads a release AAB without running `flutter analyze` or `flutter test`.
- **Code generation**: Generated Drift, Freezed, JSON, and Riverpod files (`*.g.dart`, `*.freezed.dart`) are committed to git. `analysis_options.yaml` enables `very_good_analysis` and `custom_lint` while excluding `**/*.g.dart` and `**/*.freezed.dart`.
- **Database**: `AppDatabase` is at `schemaVersion == 11` with incremental `onUpgrade` steps from v1 to v11, 7 tables, 7 DAOs, and an existing `AppDatabase.forTesting(super.e)` constructor. `sqlite3` is present in `pubspec.lock`.
- **Existing tests**: 5 unit test files currently exist in `test/` (`tax_brackets_test.dart`, `relationship_test.dart`, `ocr_service_test.dart`, `refund_simulation_service_test.dart`, `annual_summary_with_dependents_test.dart`). `mocktail` is already in `dev_dependencies`.
- **Unused directories**: `lib/features/auth/` contains only empty subdirectories (`data/`, `presentation/providers/`, `presentation/screens/`), with zero tracked files and zero references across `lib/` and `test/`.

## Goals / Non-Goals

**Goals:**
- Run deterministic, fast static analysis, codegen freshness verification, and unit/integration tests with coverage on every PR and push to `main`.
- Block Play Store internal-track deployments in `deploy_android.yml` unless quality gates pass, before decoding signing secrets or running Gradle builds.
- Achieve high-confidence automated test coverage across all 7 Drift DAOs, schema migrations (v1→v11), and 7 core services without requiring emulators, network access, or wall-clock assumptions.
- Remove the empty `lib/features/auth/` directory tree.

**Non-Goals:**
- Changing runtime application behavior or fixing latent domain bugs uncovered during testing (such as 7-digit CNAE code division math in `CnaeCategoryMapper`); any runtime fixes belong in dedicated changes with specs.
- Enforcing a hard minimum coverage percentage threshold in CI before establishing an initial baseline.
- Adding iOS build/release pipelines or full emulator/integration-driver UI tests.
- Removing generated files from git tracking.

## Decisions

### D1: Reusable CI workflow (`ci.yml`) gating `deploy_android.yml`

**Decision:** Create `.github/workflows/ci.yml` triggered on `pull_request`, `push` to `main`, and `workflow_call`. Update `.github/workflows/deploy_android.yml` to declare a `verify` job that invokes `./.github/workflows/ci.yml` and gate the existing `deploy` job with `needs: [verify]`.

**CI job steps (`ci.yml`):**
1. `actions/checkout@v6`
2. Install SQLite shared library on Ubuntu (`sudo apt-get update && sudo apt-get install -y libsqlite3-dev`) so Drift's `NativeDatabase.memory()` resolves `libsqlite3.so` reliably on Linux runners.
3. `subosito/flutter-action@v2` (`channel: stable`, `cache: true`) + `actions/cache@v5` for `~/.pub-cache` (matching `deploy_android.yml`).
4. `flutter pub get`
5. `dart run build_runner build --delete-conflicting-outputs`
6. Verify generated files are up to date: fail if `git status --porcelain -- '*.g.dart' '*.freezed.dart'` is non-empty (and print `git diff --stat` on failure for actionable diagnostics).
7. `flutter analyze`
8. `flutter test --coverage`
9. Upload `coverage/lcov.info` via `actions/upload-artifact@v4` (non-blocking visibility into test coverage).

**Rationale:** Using `workflow_call` keeps a single source of truth for quality checks across PRs, `main`, and deployments, and isolates signing/Play Store secrets strictly inside the `deploy` job so failed quality gates never touch release secrets.

**Alternatives considered:**
- *Inline `flutter analyze` and `flutter test` steps inside `deploy_android.yml`'s `deploy` job:* Avoids a second checkout/setup step on `main`, but duplicates workflow maintenance and runs in the same job context as deployment secrets.

### D2: Scoped codegen freshness check

**Decision:** Check git cleanliness specifically for generated outputs (`*.g.dart` and `*.freezed.dart`) after `build_runner`, rather than an unscoped `git diff --exit-code` alone, while also detecting untracked newly generated files via `git status --porcelain`.

**Rationale:** `git diff --exit-code` alone misses newly generated untracked files when a developer forgets to commit a new `.g.dart` file, whereas `git status --porcelain -- '*.g.dart' '*.freezed.dart'` catches both modified and untracked generated files cleanly.

### D3: In-memory SQLite testing for Drift DAOs and v1→v11 migrations

**Decision:**
- **DAO tests**: Instantiate a fresh `AppDatabase.forTesting(NativeDatabase.memory())` per test in `setUp` and close it in `tearDown`. Organize tests mirroring `lib/core/database/daos/` under `test/core/database/daos/` covering all 7 DAOs (`expense_dao_test.dart`, `receipt_dao_test.dart`, `dependents_dao_test.dart`, `recurring_expense_dao_test.dart`, `cnpj_preference_dao_test.dart`, `app_settings_dao_test.dart`, `filter_favorite_dao_test.dart`). Explicitly test soft-delete exclusion (`deleted_at IS NULL`), `watch*` streams, date boundary exclusivity (`>= start` and `< end`), sorting orders in `ExpenseDao.searchFiltered`, `ReceiptDao.watchArchivedReceiptsWithExpense()` inner join, and upsert conflict updates.
- **Migration tests** (`test/core/database/app_database_migration_test.dart`): Use `package:sqlite3/sqlite3.dart` (or raw `NativeDatabase.memory(setup: ...)` pre-populated before Drift runs migrations) to construct a v1 SQLite database (`expenses` and `receipts` tables with v1 columns, sample rows, and `PRAGMA user_version = 1`), open `AppDatabase.forTesting(...)` against it, and verify:
  - Upgrade completes to `PRAGMA user_version == 11`.
  - Pre-existing v1 expense and receipt rows are preserved with expected defaults (`origem = 'MANUAL'`, nullable new columns).
  - All columns added in v2, v3, v6, v7 and all tables added in v4, v5, v8, v9, v11 exist and support CRUD through their DAOs.
  - All 4 indexes created in v10 (`idx_expenses_date`, `idx_expenses_deleted_at`, `idx_expenses_category`, `idx_receipts_expense_id`) exist in `sqlite_master`.
  - Additional intermediate upgrade test (e.g., v9 → v11) verifies idempotency (`CREATE INDEX IF NOT EXISTS` and `dependents` table creation).

**Alternatives considered:**
- *Drift `SchemaVerifier` with exported JSON schema snapshots:* Requires generating and maintaining 11 historical schema JSON files retroactively. Testing against raw SQLite v1/intermediate DDL directly exercises `AppDatabase.migration.onUpgrade` with minimal overhead.

### D4: Service test architecture and minimal testability seams

To keep CI 100% deterministic across timezones, calendar dates, and headless Linux runners without altering runtime behavior:

1. **`ExportService`** (`test/features/annual_summary/data/export_service_test.dart`):
   - **PDF**: Call the existing `@visibleForTesting buildPdfBytes(summary, expenses, fixedNow, fontBundle)` by loading `assets/fonts/Inter-{Regular,SemiBold,Bold}.ttf` from disk via `File(...).readAsBytesSync()` wrapped in `ByteData.sublistView(...)`. Assert valid PDF header (`%PDF-`), non-empty byte stream, multi-category rendering, education cap surplus rendering, empty expense list handling, CNPJ formatting (14-digit vs non-14-digit), and unknown category fallback.
   - **CSV**: Add a `@visibleForTesting String buildCsvContent(List<Expense> expenses)` helper used internally by `generateCsv` (preserving exact output including UTF-8 BOM `\uFEFF`), and test both `buildCsvContent` directly and `generateCsv` end-to-end by overriding `PathProviderPlatform` / mocking the `plugins.flutter.io/path_provider` method channel to a temp directory (`Directory.systemTemp.createTempSync()`). Verify filename pattern (`DeduzAi_IR_<year>_*.csv`), UTF-8 BOM prefix, header columns, centavos-to-reais formatting, `sim`/`nao` receipt indicator, null fields, and CSV escaping for descriptions containing commas or quotes.
2. **`SearchService`** (`test/features/search/domain/search_service_test.dart`):
   - Test `SearchService.normalizeText` across Portuguese accented characters (`àáâãä`, `èéêë`, `ìíîï`, `òóôõö`, `ùúûü`, `ç`) and mixed casing.
   - Test `searchExpenses` against an in-memory `AppDatabase` (`db.expenseDao`, `db.receiptDao`) covering category filtering, date range, amount min/max, all 5 `SearchSortOrder` variants, accent-insensitive description and `beneficiario` query matching, and `SearchReceiptFilter.{all, withReceipt, withoutReceipt}` (plus soft-deleted expense exclusion).
3. **`MonthlySummaryService`** (`test/features/monthly_summary/domain/monthly_summary_service_test.dart`):
   - Pure unit tests using `const AnnualSummaryService()`: monthly vs. YTD category aggregation, YTD education cap calculation exceeding monthly spend, positive/negative/zero `percentChangeVsPrev`, `null` `percentChangeVsPrev` when previous month has zero spend, and `isEmpty`.
4. **`RecurringExpenseService`** (`test/features/recurring_expenses/domain/recurring_expense_service_test.dart`):
   - Add an optional `DateTime Function()? clock` constructor parameter (defaulting to `DateTime.now`) so `_today()` is deterministic without changing production wiring or Riverpod providers.
   - Unit-test `computeNextDueDate` for `semanal`, `quinzenal` (multi-step advancement from `referenceDate`), `mensal` (month-end clamping e.g. day 31 → Feb 28/29 and Apr 30, Dec → Jan year rollover, custom `dayOfMonth`), and `anual` (Feb 29 leap year → non-leap year clamping).
   - Test `createTemplate`, `updateTemplate`, `registerOccurrence` (asserting `origem == 'RECORRENTE'` and updated `nextDueDate`), `registerAllPending` (multi-month catch-up and the 36-occurrence safety cap), `registerAllDueNow` (skips inactive and future templates), `activateTemplate`/`deactivateTemplate`, and `deleteTemplate` (soft delete).
5. **`CnpjCategorizationService` & `CnaeCategoryMapper`** (`test/features/expense_entry/domain/cnpj_categorization_service_test.dart`):
   - Use `mocktail` mocks for `CnpjPreferenceDao` and `CnpjApiService` to test `suggestCategory` (hit/miss), `savePreference`, and `lookup` (cache hit bypasses API; cache miss calls API, prefers `nomeFantasia` over `razaoSocial`, caches result with fallback `saude` when CNAE is unmapped; API returning `null` returns empty `CnpjLookupResult()` without writing to cache).
   - Add an integration test pairing `CnpjCategorizationService` with an in-memory `AppDatabase`'s `cnpjPreferenceDao` and a mocked `CnpjApiService` to verify second lookup hits local SQLite cache.
   - Test `CnaeCategoryMapper.categoryFromCnae` for current behavior (`86xx` → `saude`, `85xx` → `educacao`, `65xx`/`66xx` → `previdenciaPrivada`, unmapped → `null`). Note: `CnaeCategoryMapper` currently computes `(cnaeFiscal ~/ 100) % 100`, which extracts the first two digits for 4-digit integers but not 7-digit BrasilAPI CNAE integers; this behavior is documented and left unchanged here to preserve the no-runtime-behavior-change boundary.
6. **`NotificationScheduler` & `BusinessDayHelper`** (`test/features/notifications/domain/notification_scheduler_test.dart` and `business_day_helper_test.dart`):
   - Add an optional `DateTime Function()? clock` constructor parameter (defaulting to `DateTime.now`) to `NotificationScheduler` so `scheduleAll()` can be tested deterministically across any date (including March IR season and month-end boundaries) with zero production behavior change.
   - Mock `NotificationService` (`class MockNotificationService extends Mock implements NotificationService {}`), `AppSettingsDao`, and `ExpenseDao` with `mocktail`.
   - Test `BusinessDayHelper`: `lastBusinessDayOfMonth` (month ending on weekday, Saturday, Sunday, leap Feb 29), `subtractBusinessDays` (crossing weekend), and `monthlyReminderTrigger` (D-2 at default 08:00 and custom hour).
   - Test `NotificationScheduler.scheduleAll`: `none`/`daily`/`weekly`/`monthly` frequencies; `ReminderTimeOfDay` hour mapping (`morning`/`afternoon`/`evening`); legacy `monthlyReminderEnabled == 'false'` migration fallback; monthly pre-trigger scheduling; monthly post-trigger cancellation when `countExpensesInMonth > 0`; monthly post-trigger catch-up scheduling when `countExpensesInMonth == 0` (before/after chosen hour and month-end guard); December → January next-month pre-scheduling; March IR season reminder (non-March ignored, already accessed cancels, before March 5 schedules March 5 09:00, on/after March 5 schedules tomorrow 09:00, March 31 boundary).

### D5: Removal of empty `lib/features/auth/` directories

**Decision:** Delete `lib/features/auth/` and its empty subdirectories. Because git does not track empty directories, verify via `git status` and grep that no files or imports reference `features/auth`.

## Risks / Trade-offs

- **[Missing `libsqlite3.so` on Linux CI runners]** → Install `libsqlite3-dev` explicitly in `.github/workflows/ci.yml` so Drift `NativeDatabase.memory()` always initializes cleanly on `ubuntu-latest`.
- **[Flutter stable channel drift breaking `flutter analyze` or `build_runner`]** → Both `ci.yml` and `deploy_android.yml` track `channel: stable` consistently, so SDK updates surface on PRs via CI before reaching `main`.
- **[Codegen check false positives from formatting or timestamps]** → Run `dart run build_runner build --delete-conflicting-outputs` and inspect only `*.g.dart` and `*.freezed.dart` via `git status --porcelain`; locally verify zero diff before merging.
- **[`sqlite3` package imported in migration test is currently transitive]** → Check `very_good_analysis` `depend_on_referenced_packages` lint rule: if importing `package:sqlite3/sqlite3.dart` triggers a lint warning, either add `sqlite3` to `dev_dependencies` in `pubspec.yaml` or run raw SQL via Drift's `NativeDatabase.memory(setup: (rawDb) { ... })` callback (whose parameter type is inferred without needing a direct `package:sqlite3` import). Using `NativeDatabase.memory(setup: (db) => db.execute(...))` avoids adding any new `pubspec.yaml` dependency!
- **[`path_provider` method channel mocking in `ExportService` CSV tests]** → Calling `TestWidgetsFlutterBinding.ensureInitialized()` and registering a mock handler on `MethodChannel('plugins.flutter.io/path_provider')` (or `PathProviderPlatform.instance`) avoids adding `path_provider_platform_interface` to `dev_dependencies` while still exercising the real `generateCsv` file-write path.
- **[Latent 7-digit CNAE bug in `CnaeCategoryMapper`]** → Left intact to honor zero runtime behavior change; file a follow-up OpenSpec change to fix CNAE division extraction with specs.
