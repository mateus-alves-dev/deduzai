# Proposal

## Why

DeduzAí captures tax-deductible receipts effectively and prepares annual IRPF dossiers in March–April, but experiences a 10-month engagement gap from May through February when taxpayers receive little recurring feedback and forget to keep their records up to date. Currently, `NotificationScheduler` sends a generic monthly reminder that cancels as soon as a single expense exists—even when recurring rules or receipts are still pending—lacks deep-linking to an action screen, and offers no monthly closing ritual or year-round continuity view.

## What Changes

- **Guided Monthly Check-in (`/checkin?year=YYYY&month=MM`)**: Introduce a lightweight, 2-minute monthly closing flow where the taxpayer reviews (1) pending recurring expenses due in that month, (2) missing or inaccessible receipts, missing `Saúde`/`Educação` provider identification (CNPJ or `beneficiario`), and potential duplicate alerts scoped to that month, and (3) a monthly deductible total and receipt-coverage summary.
- **Zero-guilt closing & live status tracking**: Allow users with zero recorded expenses and zero pending recurrences in a non-future month to confirm `"Não tive gastos dedutíveis neste mês"` with one tap so quiet months still count as up to date. Allow closing months that still have pending issues via `"Fechar mês mesmo assim"` (honestly surfaced as closed with pending issues until fixed), allow reopening a closed month, and recompute status dynamically if expenses, receipts, or recurrences change later.
- **Home contextual check-in prompt & 12-month Annual Summary calendar**: Add a compact contextual card on `ExpenseListScreen` highlighting annual progress (`"X/12 meses em dia"`) and surfacing at most one actionable month (an unclosed immediately prior month or the current month during its closing window / with issues), plus an interactive 12-month (`Jan`–`Dez`) calendar grid on `AnnualSummaryScreen` for the selected fiscal year.
- **Contextual local notifications & deep-link routing**: Evolve `NotificationScheduler` and `NotificationService` so monthly reminders evaluate check-in completion rather than cancelling on the first expense, surface local context (pending recurrences, missing receipts/info, or a quick closing invitation) with payload `checkin:YYYY-MM`, add a 1st-business-day follow-up (`id: 1003`) if the immediately prior month remains unclosed, respect `ReminderFrequency` and `ReminderTimeOfDay`, and route notification taps directly to `/checkin?year=YYYY&month=MM`.
- **Local persistence, backup compatibility & LGPD erasure**: Add a new Drift table `monthly_checkins` (`AppDatabase.schemaVersion` 12 → 13) included automatically in portable `.zip` backups/restores and wiped alongside cancelling check-in notifications in `LocalDataErasureService.eraseAllData()`.
- **Explicitly Out of Scope**: Cloud sync or server-triggered push notifications, gamified points/leaderboards or punitive daily streaks, OS home-screen widgets, and bank/email scraping.

## Capabilities

### New Capabilities

- `monthly-tax-checkin`: Guided monthly closing ritual, live month status evaluation across the 12-month fiscal calendar, contextual Home and Annual Summary entry points, zero-guilt `"Não tive gastos dedutíveis neste mês"` confirmation, contextual local check-in notifications with `checkin:YYYY-MM` deep-linking, and offline-first persistence with backup and LGPD erasure compliance.

### Modified Capabilities

<!-- Existing capabilities (`local-backup-restore`, `privacy-and-lgpd-compliance`, `tax-readiness-audit`) keep their current requirements; the new `monthly_checkins` table integrates with existing schema-versioned backup/restore and LGPD local erasure flows. -->

## Impact

- **Database (`lib/core/database/`)**:
  - New `MonthlyCheckins` table (`lib/core/database/tables/monthly_checkins_table.dart`) and `MonthlyCheckinDao` (`lib/core/database/daos/monthly_checkin_dao.dart`).
  - `app_database.dart`: bump `schemaVersion` from `12` to `13` with `if (from < 13)` migration creating `monthly_checkins`.
  - `providers/database_providers.dart`: expose `monthlyCheckinDaoProvider`.
- **New Feature Module (`lib/features/monthly_checkin/`)**:
  - Domain models (`MonthlyCheckinOutcome`, `MonthCheckinStatus`, `MonthCheckinReport`, `AnnualCheckinOverview`), pure-Dart `MonthlyCheckinService`, Riverpod providers/controller, `MonthlyCheckinScreen`, `MonthlyCheckinHomeCard`, and `AnnualCheckinCalendarCard`.
- **Tax Readiness (`lib/features/tax_readiness/domain/`)**:
  - Extract reusable pure-Dart compliance inspection helpers shared between `TaxReadinessAuditService` and `MonthlyCheckinService` so month-level and year-level checks stay aligned.
- **Notifications (`lib/features/notifications/`)**:
  - `domain/business_day_helper.dart`: add `firstBusinessDayOfMonth(year, month)`.
  - `data/notification_service.dart` & `domain/notification_scheduler.dart`: contextual check-in reminder (`id: 1001`), prior-month follow-up (`id: 1003`), and `checkin:YYYY-MM` payload.
- **Existing Screens, Routing & Erasure (`lib/features/`, `lib/app/`)**:
  - `lib/app/router.dart`: add `/checkin` route and handle `checkin:YYYY-MM` in `routeNotificationTap`.
  - `lib/features/expense_list/presentation/screens/expense_list_screen.dart`: mount `MonthlyCheckinHomeCard`.
  - `lib/features/annual_summary/presentation/screens/annual_summary_screen.dart`: mount `AnnualCheckinCalendarCard`.
  - `lib/features/settings/domain/local_data_erasure_service.dart`: delete `monthly_checkins` rows and cancel check-in notification `id: 1003`.
- **Dependencies**: None (uses existing `drift`, `freezed_annotation`, `flutter_riverpod`, `go_router`, `flutter_local_notifications`, `intl`).
