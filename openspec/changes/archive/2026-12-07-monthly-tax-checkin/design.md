# Design

## Context

DeduzAí uses a feature-first Clean Architecture (`Screen -> Riverpod Provider -> Pure-Dart Service -> DAO -> Drift SQLite`), offline-first local storage (`AppDatabase.schemaVersion == 12`), GoRouter navigation (`ShellRoute` tabs + root-navigator detail routes), and `flutter_local_notifications` via `NotificationScheduler` and `NotificationService`.

Relevant constraints and existing components shaping this design (see `proposal.md` for product motivation and `specs/monthly-tax-checkin/spec.md` for behavioral contracts):

- **Compliance audit already exists**: `TaxReadinessAuditService` (`lib/features/tax_readiness/domain/tax_readiness_audit_service.dart`) evaluates missing/inaccessible receipts, missing `Saúde`/`Educação` `cnpj` or `beneficiario`, pending `RecurringExpense` occurrences, and same-day/amount/category duplicates for a fiscal year.
- **Notifications are currently generic**: `NotificationService` (`lib/features/notifications/data/notification_service.dart`) holds `_monthlyReminderId = 1001` and `_irSeasonReminderId = 1002`; `NotificationScheduler` (`lib/features/notifications/domain/notification_scheduler.dart`) cancels `1001` as soon as `countExpensesInMonth > 0` and only routes `summary:<year>` in `routeNotificationTap` (`lib/app/router.dart`).
- **Backup & LGPD erasure**: `BackupArchiveService` inspects `db.schemaVersion` dynamically (`maxSupportedSchemaVersion: db.schemaVersion`), so adding a Drift table with an `onUpgrade` migration automatically preserves check-in data in `.zip` backups. `LocalDataErasureService` (`lib/features/settings/domain/local_data_erasure_service.dart`) explicitly lists every user table to clear and notification IDs to cancel.

## Goals / Non-Goals

**Goals:**
- Persist monthly check-in outcomes locally in Drift with reactive updates across Home, Annual Summary, and `/checkin`.
- Share pure-Dart compliance checks between `TaxReadinessAuditService` and `MonthlyCheckinService` so month-level and year-level audits never diverge.
- Derive month status live from DB streams + check-in record so post-close edits immediately reflect reality without stale flags.
- Replace premature D-2 reminder cancellation with check-in-aware contextual notifications (`id: 1001` and `id: 1003`) and deep-link routing (`checkin:YYYY-MM`).
- Preserve zero-network offline privacy, `.zip` backup round-trips, and atomic LGPD full erasure.

**Non-Goals:**
- Server push notifications, cloud account sync, or cross-device check-in synchronization.
- Punitive streak resets, XP/points, or daily check-in nudges.
- Refactoring `TaxReadinessAuditService` public API or `TaxReadinessReport` shape.
- Adding OS home-screen widgets.

## Decisions

### 1. Dedicated Drift Table `MonthlyCheckins` (Schema v12 -> v13)

Create `lib/core/database/tables/monthly_checkins_table.dart` and `lib/core/database/daos/monthly_checkin_dao.dart`:

- Columns:
  - `year`: `integer()`
  - `month`: `integer()` (`1..12`)
  - `outcome`: `text()` (`'completed'` or `'no_expenses'`)
  - `completedAt`: `dateTime()`
  - `updatedAt`: `dateTime()`
  - Primary key: `{year, month}` (enforces at most one record per `(year, month)` at SQLite level).
- Bump `AppDatabase.schemaVersion` from `12` to `13` with `if (from < 13) await m.createTable(monthlyCheckins);`.
- Expose `watchByYear(int year)`, `getByMonth(int year, int month)`, `upsertCheckin(...)` (using `insertOnConflictUpdate`), and `deleteByMonth(int year, int month)` in `MonthlyCheckinDao`, plus `monthlyCheckinDaoProvider` in `lib/core/database/providers/database_providers.dart`.

*Alternatives considered*: Storing a JSON map inside `AppSettings` (`app_settings` table). Rejected because `AppSettings` is untyped key/value storage without per-year indexed streams, risks race conditions on concurrent edits, and forces manual JSON parsing in backup/diagnostic flows. A typed table is idiomatic Drift and integrates seamlessly with `AppDatabase` migrations and `LocalDataErasureService`.

### 2. Shared Pure-Dart Audit Primitives & Live Status Derivation

Extract reusable pure-Dart check helpers from `TaxReadinessAuditService` (either as static/package-internal functions in `lib/features/tax_readiness/domain/compliance_checks.dart` or shared pure-Dart helpers imported by both services) covering:
- Missing/inaccessible receipt evaluation (`candidateReceiptPathsFor` + `fileExists`)
- `Saúde` / `Educação` missing `cnpj` / `beneficiario` check
- Duplicate bucketing (`(year, month, day, amountInCents, category)`)
- Recurring occurrence collection within an arbitrary `[windowStart, cutoff]` date range (`_collectDueDatesInWindow`).

Implement `MonthlyCheckinService` (`lib/features/monthly_checkin/domain/monthly_checkin_service.dart`) as pure Dart taking:
- `year`, `expenses` (year-scoped), `receiptPathsByExpenseId`, `recurringTemplates`, `checkins` (from `MonthlyCheckinDao`), `fileExists`, and `asOf`.

Status derivation per `(year, month)` follows this deterministic state machine:

```text
  [month > asOfMonth] ----------------------------------> future

  [month <= asOfMonth]
     |-- no checkin record:
     |      |-- hasIssues == true  ---------------------> needsReview
     |      '-- hasIssues == false ---------------------> open
     |
     |-- checkin.outcome == no_expenses:
     |      |-- expenses == 0 && pendingRecurring == 0 -> noExpensesConfirmed
     |      '-- otherwise (invalidated by later edit) -> needsReview / open
     |
     '-- checkin.outcome == completed:
            |-- hasIssues == false ---------------------> upToDate
            '-- hasIssues == true  ---------------------> closedWithIssues
```

*Rationale*: Storing only user intent (`completed` / `no_expenses`) while computing `MonthCheckinStatus` dynamically prevents stale "up to date" badges whenever a user adds a receiptless expense later, deletes a receipt file, confirms a recurring item from another screen, or resolves the last issue in `TaxReadinessAuditScreen`.

### 3. Dual-Surface Entry Points & Guided Check-in Flow

```text
  ExpenseListScreen                         AnnualSummaryScreen
  (MonthlyCheckinHomeCard)                  (AnnualCheckinCalendarCard)
     - Shows "X/12 meses em dia"               - Selected fiscalYear
     - Picks at most 1 priority month:         - 3x4 grid: Jan..Dez
       1. Immediately prior month if           - Each cell: short month,
          unclosed (incl. Dec of year-1)         icon + semantic status,
       2. Current month if unclosed and          tap opens /checkin
          (within last 7 days OR has issues)   - Future cells disabled
     - Calm compact state otherwise
              \                                       /
               \                                     /
                v                                   v
           /checkin?year=YYYY&month=MM (MonthlyCheckinScreen)
             1. Pending recurrences -> showRecurringRegistrationSheet
             2. Month compliance issues -> /expenses/:id/receipt or /expenses/:id
             3. Month summary (total BRL + receipt coverage %)
             Actions:
               - "Fechar mes" (0 issues, >=1 expense)
               - "Fechar mes mesmo assim" (issues > 0)
               - "Nao tive gastos dedutiveis neste mes" (0 expenses, 0 due recurrences)
               - "Reabrir mes" (when closed record exists)
```

*Alternatives considered*: Replacing `MonthlySummaryScreen` with the check-in screen or adding a 5th bottom-nav tab. Rejected because a 5th bottom tab adds permanent navigation chrome for a once-a-month workflow, and `MonthlySummaryScreen` serves exploratory analytics (charts/CSV/PDF). A contextual Home card + Annual Summary 12-month grid + root-navigator `/checkin` route keeps everyday navigation fast and focused.

*Home backlog protection*: Existing users upgrading to v13 may have 6–11 unclosed earlier months. Limiting `MonthlyCheckinHomeCard` to only the immediately prior month (handling Jan -> Dec of `year - 1`) or current month avoids nagging about old history on Home while still letting users backfill earlier months cleanly on the Annual Summary 12-month grid.

### 4. Notification Architecture & Schedule Rules

Extend `BusinessDayHelper` with `firstBusinessDayOfMonth(int year, int month)` and extend `NotificationService` & `NotificationScheduler`:

- **Notification IDs**:
  - `1001` (`_monthlyReminderId`): Current-month check-in closing reminder on D-2 business days (or daily/weekly per `ReminderFrequency`), payload `checkin:YYYY-MM`.
  - `1002` (`_irSeasonReminderId`): Existing March IR season reminder (`summary:<year>`), unchanged.
  - `1003` (`_priorMonthFollowupId`): New dedicated follow-up for an unclosed immediately preceding month, scheduled on the 1st business day of the current month (or next occurrence at configured `ReminderTimeOfDay` through calendar day 5 if missed), payload `checkin:<prevYear>-<prevMonth>`.
- **Scheduling rules**:
  - If `ReminderFrequency.none`: cancel `1001` and `1003`.
  - Otherwise for current month (`1001`): evaluate live `MonthCheckinReport` for `(now.year, now.month)`:
    - Note that if `ReminderFrequency.monthly` is active and the current month is already closed cleanly (`upToDate` or `noExpensesConfirmed`), cancel `1001` for this month and schedule next month's D-2 reminder (`nextTrigger`) instead of checking `countExpensesInMonth > 0`.
    - When unclosed (or `closedWithIssues`), compose contextual Portuguese copy summarizing pending recurrences (`N recorrência(s) pendente(s)`) or missing receipts/info (`N pendência(s) para revisar`), or an invitation to close the month in 2 minutes when clean.
  - For immediately prior month (`1003`): check `prevYear/prevMonth` (Dec of `now.year - 1` when `now.month == 1`). If `now.day <= 5` and prior month status is unclosed (`open` or `needsReview`), schedule `1003` for the 1st business day (or next valid slot at `tod.hour` before day 6). If prior month is closed or `now.day > 5`, cancel `1003`.
  - Trigger `NotificationScheduler.scheduleAll()` (wrapped defensively in `try/catch PlatformException` matching `bootstrap.dart` / `BackupController`) whenever `MonthlyCheckinController` saves or reopens a month, as well as on startup, backup restore, and reminder setting changes.

*Alternatives considered*: Scheduling all 12 months ahead via `zonedSchedule`. Rejected because iOS caps pending local notifications (`64`) and pre-scheduled copy would go stale as expenses/check-ins change. Scheduling only current (`1001`) + prior follow-up (`1003`) stays deterministic and fresh.

### 5. Deep-Link Routing & Security Gate Integration

In `lib/app/router.dart`:
- Register root-level route `/checkin` (outside `ShellRoute`, matching `/search` and `/recurring`) accepting query params `year` and `month` (defaulting safely to current `(now.year, now.month)` if omitted or invalid).
- Extend `routeNotificationTap(GoRouter router, String payload)` to parse `checkin:YYYY-MM`:
  - Validate regex `^checkin:(\d{4})-(\d{2})$` and `1 <= month <= 12`.
  - Navigate to `/expenses` first and push `/checkin?year=$year&month=$month` (so tapping Back returns cleanly to the Home shell rather than leaving an empty stack).
  - Because `AppLockGate` wraps `MaterialApp.router`'s `builder` child and onboarding runs at `initialLocation: '/onboarding'`, biometric lock continues protecting the routed destination naturally on cold start and resume.

### 6. LGPD Erasure & Backup Integration

- **Backup**: `BackupService.createBackup(db)` exports the live SQLite database file and records `db.schemaVersion` (`13`) in `manifest.json`; `BackupController.pickAndInspectBackup` passes `maxSupportedSchemaVersion: db.schemaVersion`. No custom manifest serialization changes are required for `monthly_checkins`.
- **LGPD Erasure**: Update `LocalDataErasureService.eraseAllData()` to cancel `1003` (`cancelPriorMonthFollowup()`) and execute `await _db.delete(_db.monthlyCheckins).go();` inside the single atomic database erasure transaction.

## Risks / Trade-offs

- **Existing users seeing many unclosed months on upgrade** -> *Mitigation*: `MonthlyCheckinHomeCard` strictly evaluates only `(prevMonth, currentMonth)` so Home never displays a multi-month backlog wall; historical months remain peacefully inspectable in `AnnualCheckinCalendarCard` on Annual Summary.
- **Database schema upgrade from v12 to v13** -> *Mitigation*: Migration only adds a new independent table (`m.createTable(monthlyCheckins)`); zero existing tables or rows are altered, and a dedicated Drift migration unit test verifies v12 -> v13 upgrade safety.
- **Notification rescheduling errors on platforms/tests without plugin channels** -> *Mitigation*: Wrap scheduler calls from `MonthlyCheckinController` cleanly or inject `NotificationScheduler` via Riverpod so widget/unit tests can override or verify invocations without `MissingPluginException`.
- **Stale check-in UI when user returns from fixing an expense or registering a recurrence** -> *Mitigation*: `MonthlyCheckinScreen` watches reactive Riverpod `StreamProvider`s backed by Drift `watch*` queries (`expenses`, `receipts`, `recurring_expenses`, `monthly_checkins`), so edits immediately recompute the report upon return without manual refresh.
- **Pending recurring occurrences on past vs. current month boundaries** -> *Mitigation*: `MonthlyCheckinService` reuses the exact cadence stepping logic with `monthCutoff = min(asOfEndOfDay, endOfMonth)` so future dates within the current month are never falsely flagged, while past months evaluate through the last second of that month.

## Migration Plan

1. Add `MonthlyCheckins` table, generate Drift code (`dart run build_runner build --delete-conflicting-outputs`), increment `schemaVersion` from `12` to `13`, and implement `if (from < 13) await m.createTable(monthlyCheckins);` in `AppDatabase.migration`.
2. Deploy `MonthlyCheckinService` and UI surfaces; existing users start with empty `monthly_checkins` (existing months appear `open` or `needsReview` in the Annual Summary calendar without blocking any existing workflow).
3. Rollback (if ever needed prior to release): reverting the branch or restoring a pre-v13 `.zip` backup works cleanly; backups created on v13 are safely rejected on older v12 builds by `UnsupportedBackupVersionException` as already enforced by `local-backup-restore`.
