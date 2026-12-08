# monthly-tax-checkin Specification

## Purpose

Enables taxpayers to close each calendar month through a guided two-minute check-in, track year-round readiness across a 12-month fiscal calendar, and receive contextual local reminders that deep-link directly to monthly review.

## Requirements

### Requirement: Monthly check-in persistence and idempotent recording
The system SHALL persist at most one local check-in record per `(year, month)` pair with outcome `completed` or `no_expenses` and completion/update timestamps, updating the existing record idempotently when re-saved and deleting it when reopened.

#### Scenario: Closing a month with expenses persists a completed check-in
- **WHEN** the user completes the monthly check-in for November 2026 (`2026-11`)
- **THEN** the system stores a single local check-in record for `(2026, 11)` with outcome `completed` and timestamps

#### Scenario: Re-saving a month updates the existing record idempotently
- **WHEN** a check-in record already exists for `(2026, 11)` and the user completes or updates the check-in again
- **THEN** the system updates the existing `(2026, 11)` record without creating duplicate rows

#### Scenario: Reopening a month removes its check-in record
- **WHEN** the user triggers `"Reabrir mês"` on a closed month `(2026, 11)`
- **THEN** the system deletes the `(2026, 11)` check-in record so the month returns to an unclosed status

### Requirement: Live month status derivation across a fiscal year
The system SHALL deterministically derive each calendar month's status (`future`, `open`, `needsReview`, `upToDate`, `noExpensesConfirmed`, or `closedWithIssues`) from the evaluation date, stored check-in record, and live month compliance issues.

#### Scenario: Future calendar month is marked as future
- **WHEN** a month `(year, month)` begins strictly after the evaluation date's year and month
- **THEN** its derived status is `future` regardless of stored records

#### Scenario: Unclosed non-future month without issues is open
- **WHEN** a non-future month has no stored check-in record and zero month-scoped compliance issues
- **THEN** its derived status is `open`

#### Scenario: Unclosed non-future month with issues requires review
- **WHEN** a non-future month has no stored check-in record and at least one month-scoped compliance issue
- **THEN** its derived status is `needsReview`

#### Scenario: Closed month without issues is up to date
- **WHEN** a non-future month has a `completed` check-in record and zero month-scoped compliance issues
- **THEN** its derived status is `upToDate`

### Requirement: Live status updates after post-closing changes
The system SHALL re-evaluate a closed month's status dynamically whenever expenses, receipts, or recurring rules in that month change, downgrading to pending when issues arise and auto-upgrading once all issues are resolved.

#### Scenario: Adding a receiptless expense downgrades an up-to-date month
- **WHEN** a month is `upToDate` (`completed`) and the user later adds an expense in that month without a receipt
- **THEN** its live status automatically transitions to `closedWithIssues`

#### Scenario: Adding an expense invalidates a no-expenses confirmation
- **WHEN** a month has outcome `no_expenses` and an expense or due recurring occurrence is later recorded in that month
- **THEN** its live status no longer reports `noExpensesConfirmed` and transitions to `needsReview` (if issues exist) or `open` (if no issues exist)

#### Scenario: Resolving the final issue upgrades a closed-with-issues month
- **WHEN** a month has status `closedWithIssues` and the user resolves the last missing receipt, provider field, duplicate, or due recurrence
- **THEN** its live status automatically transitions to `upToDate`

### Requirement: Monthly check-in scoping and issue detection
The system SHALL scope each monthly check-in strictly to non-deleted expenses dated within `(year, month)` and active, non-deleted recurring rules due within that month up to the evaluation date, applying the same receipt, provider, and duplicate rules as the annual audit.

#### Scenario: Expenses and issues are scoped strictly to the target month
- **WHEN** a user opens the check-in for `2026-11` while `2026-10` and `2026-12` contain expenses without receipts
- **THEN** only non-deleted expenses dated in November 2026 and their missing receipts, missing `Saúde`/`Educação` CNPJ or beneficiary, same-day/amount/category duplicates, and November due recurrences appear in the `2026-11` check-in

#### Scenario: Due recurring occurrences are capped at the evaluation date
- **WHEN** evaluating the current month on `2026-12-06` and an active monthly recurring rule has `nextDueDate` on `2026-12-20`
- **THEN** the `2026-12-20` occurrence is not flagged as overdue during the check-in on `2026-12-06`

#### Scenario: Past month includes all due occurrences through month end
- **WHEN** evaluating a completed past month (such as `2026-11` evaluated on `2026-12-06`) and an active recurring rule has an unconfirmed due date on `2026-11-28`
- **THEN** the `2026-11` check-in flags that recurring rule as pending for November 2026

### Requirement: Zero-guilt confirmation for months without deductible expenses
The system SHALL allow confirming `"Não tive gastos dedutíveis neste mês"` only on non-future months with zero non-deleted expenses and zero pending recurring occurrences, counting those months as up to date in annual progress.

#### Scenario: Confirming no deductible expenses in a quiet month
- **WHEN** a non-future month has zero non-deleted expenses and zero pending recurring occurrences and the user taps `"Não tive gastos dedutíveis neste mês"`
- **THEN** the system records outcome `no_expenses`, marks the month as `noExpensesConfirmed`, and counts it toward the fiscal year's up-to-date total

#### Scenario: Zero-guilt action is unavailable when expenses or due recurrences exist
- **WHEN** a month contains at least one non-deleted expense or at least one pending recurring occurrence
- **THEN** the `"Não tive gastos dedutíveis neste mês"` option is not available as a valid shortcut for that month

### Requirement: Guided monthly check-in screen and one-tap remediation
The system SHALL provide a dedicated check-in route (`/checkin?year=YYYY&month=MM`) displaying monthly pending recurrences, compliance issues, and deductible totals with one-tap navigation to fix each issue before closing.

#### Scenario: Guided screen shows monthly summary and issue sections
- **WHEN** the user navigates to `/checkin?year=2026&month=11`
- **THEN** the screen displays the month title, status badge, pending recurring rules for November 2026, month-scoped missing receipts, missing provider info, and potential duplicates, plus the month's deductible total and receipt coverage percentage

#### Scenario: One-tap remediation links open the relevant fix flow
- **WHEN** the user taps a pending recurring rule, a missing-receipt expense, or a missing-provider/duplicate expense inside `/checkin?year=2026&month=11`
- **THEN** the system opens the recurring registration sheet, the receipt attachment view, or the expense edit form respectively, and refreshes the check-in state upon return

### Requirement: Flexible closing with pending issues and reopening
The system SHALL allow users to confirm `"Fechar mês"` when zero issues exist or `"Fechar mês mesmo assim"` when issues remain, and to reopen any already closed month.

#### Scenario: Clean month closes via primary action
- **WHEN** a month has expenses and zero compliance issues and the user taps `"Fechar mês"`
- **THEN** the system persists outcome `completed` and sets the month status to `upToDate`

#### Scenario: Month with pending issues closes honestly as closed with issues
- **WHEN** a month still has unresolved missing receipts, provider info, duplicates, or pending recurrences and the user taps `"Fechar mês mesmo assim"`
- **THEN** the system persists outcome `completed` while displaying status `closedWithIssues` until those issues are resolved

#### Scenario: User reopens a previously closed month
- **WHEN** the user views a month with status `upToDate`, `noExpensesConfirmed`, or `closedWithIssues` and taps `"Reabrir mês"`
- **THEN** the system deletes the check-in record and returns the month to `open` or `needsReview`

### Requirement: Home contextual check-in card
The expenses Home screen SHALL render a compact contextual check-in card highlighting annual progress (`"X/12 meses em dia"`) and surfacing at most one actionable month without overwhelming users with historical backlog.

#### Scenario: Unclosed immediately prior month takes priority on Home
- **WHEN** on `2026-12-06` the immediately preceding month (`2026-11`) is unclosed (`open` or `needsReview`)
- **THEN** the Home check-in card prompts the user to review and close `Novembro/2026` with a single tap to `/checkin?year=2026&month=11`

#### Scenario: Current month appears on Home during closing window or when issues exist
- **WHEN** the immediately prior month is already closed and the current month is unclosed either within the final 7 days of the month or with active compliance issues
- **THEN** the Home check-in card prompts the user for the current month and displays the current year's `"X/12 meses em dia"` counter

#### Scenario: All actionable months up to date shows compact calm state
- **WHEN** the immediately prior month is closed and the current month is either closed or early in the month with zero pending issues
- **THEN** the Home check-in card remains calm and compact (or collapsed to a subtle `"X/12 meses em dia"` pill) linking to the annual summary calendar

### Requirement: Annual summary 12-month fiscal calendar grid
The Annual Summary screen SHALL render an interactive 12-month (`Jan`–`Dez`) calendar grid for the selected fiscal year displaying `"X/12 meses em dia"` and non-color-only status indicators.

#### Scenario: Grid displays all 12 months with accessible status markers
- **WHEN** the user views the Annual Summary screen for a selected fiscal year
- **THEN** the calendar card displays all 12 months (`Jan` through `Dez`) with both color and icon/label indicators distinguishing up-to-date, no-expenses-confirmed, closed-with-issues, needs-review, open, and future months, alongside `"X/12 meses em dia"`

#### Scenario: Tapping a non-future month opens its guided check-in
- **WHEN** the user taps any month in the 12-month grid whose start is on or before the current month
- **THEN** the system navigates to `/checkin?year=<selectedYear>&month=<tappedMonth>`

#### Scenario: Future months cannot be opened for check-in
- **WHEN** the user views future months in the current fiscal year (or all months in a future fiscal year)
- **THEN** future month cells are visually muted as upcoming and do not open a check-in action when tapped

### Requirement: Contextual local check-in notifications
The system SHALL schedule the D-2 business day closing reminder based on check-in completion rather than cancelling after a single expense, using localized copy derived from local month state and attaching payload `checkin:YYYY-MM`.

#### Scenario: D-2 reminder stays active when expenses exist but month is unclosed
- **WHEN** the reminder frequency is `monthly` (or `daily`/`weekly`) and the current month has logged expenses without a closed check-in
- **THEN** the scheduler keeps the D-2 closing reminder scheduled (instead of cancelling after the first expense) with payload `checkin:YYYY-MM`

#### Scenario: D-2 reminder includes local pending context when issues exist
- **WHEN** the current month is unclosed and has pending recurring expenses or missing receipts/provider info
- **THEN** the scheduled closing reminder body communicates the local pending count (e.g., pending recurrences or receipts to complete) without transmitting data externally

#### Scenario: Closing the current month cancels its D-2 reminder
- **WHEN** the user completes the check-in (`completed` or `no_expenses`) for the current month with zero remaining issues
- **THEN** the system cancels the current month's D-2 reminder (and schedules the next month's D-2 reminder when applicable)

### Requirement: Previous-month follow-up notification and schedule preferences
The system SHALL schedule a one-off follow-up reminder on the 1st business day of the month (with catch-up through day 5) when the immediately preceding month remains unclosed, while strictly honoring the user's `ReminderFrequency` and `ReminderTimeOfDay` preferences.

#### Scenario: Unclosed prior month triggers 1st-business-day follow-up across year boundary
- **WHEN** the evaluation date is in January 2027 (days 1–5), December 2026 (`2026-12`) has no closed check-in record, and reminder frequency is not `none`
- **THEN** the scheduler schedules a dedicated follow-up notification (`id: 1003`) at the user's configured `ReminderTimeOfDay` with payload `checkin:2026-12`

#### Scenario: Closed prior month or disabled reminders cancels follow-up
- **WHEN** the immediately prior month is closed or `ReminderFrequency` is set to `none`
- **THEN** the scheduler cancels both the current-month check-in reminder and the prior-month follow-up (`id: 1003`)

### Requirement: Notification deep-link routing
The system SHALL parse `checkin:YYYY-MM` notification payloads and navigate to `/checkin?year=YYYY&month=MM` while ignoring malformed or out-of-range payloads safely.

#### Scenario: Valid check-in notification tap opens the target month check-in
- **WHEN** the user taps a local notification carrying payload `checkin:2026-11` (after onboarding and biometric lock gate pass)
- **THEN** the router navigates to `/checkin?year=2026&month=11`

#### Scenario: Malformed check-in payload is ignored safely
- **WHEN** a notification payload starts with `checkin:` with invalid year/month (e.g., `checkin:2026-13` or `checkin:abc`)
- **THEN** the router ignores the invalid payload without throwing an unhandled error

### Requirement: Offline-first privacy, backup compatibility, and LGPD erasure
The system SHALL store and evaluate all monthly check-in state strictly on-device, include check-in records in portable local `.zip` backups, and permanently erase all check-in records and cancel check-in notifications during LGPD full data erasure.

#### Scenario: Monthly check-in executes with zero network calls
- **WHEN** the user views the Home card, opens the 12-month calendar, completes or reopens a check-in, or triggers reminder rescheduling
- **THEN** all computations and storage operations complete offline with zero external network requests

#### Scenario: Local backup and restore preserves monthly check-in history
- **WHEN** the user creates a `.zip` backup containing `monthly_checkins` records and restores it on the app
- **THEN** all restored check-in records and derived 12-month statuses are preserved and notification schedules are refreshed

#### Scenario: LGPD full data erasure clears check-ins and notifications
- **WHEN** the user confirms `"Apagar todos os dados"` in Settings
- **THEN** the system deletes all rows in `monthly_checkins` atomically inside the erasure transaction and cancels the prior-month follow-up notification (`id: 1003`) alongside existing reminders
