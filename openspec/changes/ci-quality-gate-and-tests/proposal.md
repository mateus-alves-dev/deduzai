# Proposal

## Why

DeduzAí currently deploys directly to Google Play's internal track on every push to `main` without running static analysis or automated tests, and the repository only has five unit test files covering a small subset of domain logic while database DAOs, migrations, PDF/CSV exports, search, recurring expenses, monthly summaries, CNPJ categorization, and notification scheduling remain untested. Introducing a CI quality gate and comprehensive automated test suite now prevents regressions from reaching production and catches stale code-generated files before merge.

## What Changes

- **Add GitHub Actions CI workflow** (`.github/workflows/ci.yml`) triggered on pull requests and pushes to `main` (and callable via `workflow_call`) that installs dependencies (`flutter pub get`), runs `dart run build_runner build --delete-conflicting-outputs`, verifies committed generated files (`*.g.dart`, `*.freezed.dart`) are up to date via `git diff --exit-code`, runs `flutter analyze`, and runs `flutter test --coverage`.
- **Gate Android Play Store deployment** in `.github/workflows/deploy_android.yml` so Play Store release AAB builds and uploads only proceed after static analysis (`flutter analyze`) and the full test suite (`flutter test`) succeed.
- **Add unit and integration test suites** using `AppDatabase.forTesting(NativeDatabase.memory())` and `mocktail` covering critical untested paths:
  - Drift DAOs (`ExpenseDao`, `ReceiptDao`, `DependentsDao`, `RecurringExpenseDao`, `CnpjPreferenceDao`, `AppSettingsDao`, `FilterFavoriteDao`) and `AppDatabase` incremental schema migrations (v1 through v11).
  - `ExportService` (PDF byte generation via `buildPdfBytes` and CSV generation including UTF-8 BOM, headers, and formatting).
  - `SearchService` (accent normalization, query matching, combined DAO filters, and receipt presence filtering).
  - `MonthlySummaryService` (monthly vs. YTD aggregation, percentage change vs. previous month, and empty states).
  - `RecurringExpenseService` (`computeNextDueDate` across all frequencies, template lifecycle, `registerOccurrence`, `registerAllPending` safety cap, and `registerAllDueNow`).
  - `CnpjCategorizationService` (local cache hit/miss, BrasilAPI fallback, CNAE category mapping, and preference persistence).
  - `NotificationScheduler` and `BusinessDayHelper` (business-day D-2 calculation, reminder frequency modes, legacy setting fallback, expense-aware monthly suppression, and March IR-season scheduling).
- **Remove unused empty auth scaffold directories** (`lib/features/auth/` and its empty subdirectories `data/`, `presentation/providers/`, `presentation/screens/`).

## Capabilities

### New Capabilities
<!-- None: this change introduces CI tooling, automated tests, and empty-directory cleanup with no changes to runtime application behavior. `skip_specs: true` is set in `.openspec.yaml`. -->
- None (`skip_specs: true`)

### Modified Capabilities
- None (`skip_specs: true`)

## Impact

- **CI/CD workflows**: Adds `.github/workflows/ci.yml`; updates `.github/workflows/deploy_android.yml` to enforce quality gates before accessing signing secrets or building release artifacts.
- **Test suite**: Expands `test/` from 5 files to cover database persistence/migrations and 7 core services using existing dev dependencies (`flutter_test`, `mocktail`, `drift/native.dart`). No new production dependencies are required; `path_provider_platform_interface` or test-only helpers may be used for CSV path testing.
- **Minimal testability seams (zero runtime behavior change)**: Optional clock injection (defaulting to `DateTime.now`) in `NotificationScheduler` and `RecurringExpenseService` (and/or `@visibleForTesting` helpers in `ExportService` if needed for CSV serialization) to ensure deterministic, timezone-safe, and date-independent CI runs.
- **Repository cleanliness**: Deletes untracked empty directories under `lib/features/auth/`.
