# expense-dependent-linking Specification

## Purpose

Allows Brazilian taxpayers in DeduzAí to attribute deductible expenses and recurring expense templates to either the Titular (primary taxpayer) or a specific registered dependent, enforces individual per-person Brazilian IRPF education deduction caps while preserving historical soft-deleted dependent records, and surfaces dependent attribution across forms, lists, summaries, and PDF/CSV exports.

## Requirements

### Requirement: Expense attribution to Titular or Dependent
The system SHALL allow each expense to be attributed to either the primary taxpayer (`"Titular"`) or a specific registered dependent, defaulting to `"Titular"` when no dependent is selected.

#### Scenario: Default attribution for a new expense
- **WHEN** the user creates a new expense without selecting a dependent
- **THEN** the system saves the expense attributed to `"Titular"`

#### Scenario: Attributing a new expense to an active dependent
- **WHEN** at least one active dependent is registered and the user opens the expense creation form
- **THEN** the form displays a `"Para quem é este gasto?"` selector containing `"Titular"` and every active dependent
- **AND** selecting a dependent and saving persists the expense linked to that dependent

#### Scenario: Hiding selector when no dependents exist
- **WHEN** no active dependents are registered and the user creates a new expense
- **THEN** the expense creation form omits the dependent selector and attributes the saved expense to `"Titular"`

#### Scenario: Reassigning attribution when editing an expense
- **WHEN** the user edits an existing expense and changes its attribution from `"Titular"` to an active dependent (or vice versa)
- **THEN** saving updates the expense's attribution and recalculates affected summaries immediately

#### Scenario: Attribution available across deductible categories
- **WHEN** the user creates or edits an expense in Saúde, Educação, or any other deductible category while active dependents exist
- **THEN** the user can attribute the expense to `"Titular"` or any active dependent

#### Scenario: Existing expenses remain attributed to Titular after upgrade
- **WHEN** the application upgrades an existing local database containing expenses created before dependent linking existed
- **THEN** all pre-existing expenses remain intact and are treated as attributed to `"Titular"`

### Requirement: Recurring expense dependent attribution and propagation
The system SHALL allow recurring expense templates to be attributed to `"Titular"` or an active dependent and SHALL propagate that attribution to every expense occurrence generated from the template.

#### Scenario: Creating a recurring expense linked to a dependent
- **WHEN** the user creates a recurring expense (from the expense form recurrence toggle or the recurring expense form) attributed to a dependent
- **THEN** the system saves the recurring template linked to that dependent
- **AND** any immediate or future occurrence registered from that template inherits the same dependent attribution

#### Scenario: Updating a recurring template's attribution
- **WHEN** the user edits an existing recurring template and changes its attributed person
- **THEN** future occurrences registered from the template use the updated attribution
- **AND** previously generated historical expenses retain their original attribution

### Requirement: Individual per-person education deduction cap
The system SHALL calculate the annual Brazilian IRPF education deduction cap independently for each person (`"Titular"` and each dependent who has education expenses in that fiscal year) using the configured per-person annual cap for that fiscal year, and SHALL NOT pool or transfer unused cap allowance between people.

#### Scenario: Titular exceeds cap while dependent is under cap
- **WHEN** the configured annual education cap is R$ 3.561,50, `"Titular"` has R$ 6.000,00 in Educação expenses, and Dependent A has R$ 1.000,00 in Educação expenses in the same fiscal year
- **THEN** `"Titular"` has deductible R$ 3.561,50 and non-deductible surplus R$ 2.438,50
- **AND** Dependent A has deductible R$ 1.000,00 and no surplus
- **AND** the Educação category total deductible is R$ 4.561,50 with a total surplus of R$ 2.438,50

#### Scenario: Registered dependents without education expenses do not expand Titular's cap
- **WHEN** the user has two active dependents with R$ 0,00 in Educação expenses and `"Titular"` has R$ 9.000,00 in Educação expenses for a year with a R$ 3.561,50 cap
- **THEN** the Educação deductible amount is capped at R$ 3.561,50 with a surplus of R$ 5.438,50

#### Scenario: Multiple education expenses for the same person are summed before capping
- **WHEN** Dependent A has three Educação expenses totaling R$ 4.200,00 in a year with a R$ 3.561,50 cap
- **THEN** the system sums Dependent A's expenses to R$ 4.200,00, caps Dependent A's deductible at R$ 3.561,50, and computes a surplus of R$ 638,50

#### Scenario: Multiple people each within their individual cap
- **WHEN** `"Titular"` spends R$ 3.000,00, Dependent A spends R$ 3.500,00, and Dependent B spends R$ 2.500,00 on Educação in a year with a R$ 3.561,50 cap
- **THEN** each person is within their individual cap, the Educação deductible total is R$ 9.000,00, and the surplus is zero (null)

#### Scenario: Monthly year-to-date education tracking reflects per-person caps
- **WHEN** the user views the monthly summary for a month with year-to-date Educação expenses split across `"Titular"` and one or more dependents
- **THEN** the year-to-date deductible and cap calculation applies individual per-person education caps consistently with the annual summary

### Requirement: Soft-deleted dependent historical preservation
The system SHALL preserve expense attribution and per-person cap calculations for soft-deleted dependents across all fiscal years while excluding soft-deleted dependents from selection on new expenses.

#### Scenario: Soft-deleting a dependent with linked expenses preserves history
- **WHEN** the user soft-deletes a dependent who has expenses linked in past or current fiscal years
- **THEN** the linked expenses retain their reference to that dependent
- **AND** the annual summary for those fiscal years still groups those expenses under the removed dependent with their own individual education cap and displays the dependent's name marked as removed (`"<Nome> (removido)"`)

#### Scenario: Soft-delete confirmation warns about linked expenses
- **WHEN** the user initiates removal of a dependent who has one or more linked expenses
- **THEN** the confirmation dialog informs the user of the linked expense count and clarifies that historical expenses will be preserved

#### Scenario: Editing an expense linked to a soft-deleted dependent
- **WHEN** the user opens the edit form for an expense whose linked dependent was soft-deleted
- **THEN** the selector displays the removed dependent as `"<Nome> (removido)"` as the current selection
- **AND** saving without changing the selector preserves the existing link
- **AND** the user may optionally reassign the expense to `"Titular"` or an active dependent

#### Scenario: Soft-deleted dependent unavailable for new expenses
- **WHEN** the user opens the new expense or new recurring expense form after a dependent has been soft-deleted
- **THEN** the soft-deleted dependent does not appear as a selectable option

### Requirement: Dependent attribution display in lists and summaries
The system SHALL surface dependent attribution in expense lists, recurring expense lists, and annual summary education breakdowns.

#### Scenario: Dependent badge shown on linked expenses in lists
- **WHEN** an expense or recurring template is attributed to a dependent
- **THEN** its list tile displays a compact badge with the dependent's name (or `"Dependente removido"` if the record cannot be resolved)

#### Scenario: No extra badge shown for Titular expenses in lists
- **WHEN** an expense or recurring template is attributed to `"Titular"`
- **THEN** its list tile does not show an extra person badge, keeping default tiles uncluttered

#### Scenario: Per-person education breakdown in annual summary
- **WHEN** the annual summary includes Educação expenses attributed to at least one dependent (or multiple people)
- **THEN** the Educação summary card displays a breakdown per person showing the person's label (`"Titular"`, `"<Nome>"`, or `"<Nome> (removido)"`), total spent, individual cap (`"Teto individual"`), progress indicator, and any per-person non-deductible surplus

### Requirement: Dependent attribution in IRPF exports
The system SHALL include per-person attribution in both CSV and PDF annual exports, and SHALL include per-person education cap details in PDF reports.

#### Scenario: CSV export includes dependent column
- **WHEN** the user exports an annual CSV report
- **THEN** the CSV includes a `dependente` column for every expense row populated with `"Titular"` when unlinked or the resolved dependent's name (including historical soft-deleted dependents) when linked

#### Scenario: PDF export shows person attribution per expense and education breakdown
- **WHEN** the user exports an annual PDF report
- **THEN** each expense table row includes a `PESSOA` column showing `"Titular"` or the resolved dependent's name
- **AND** when the report contains Educação expenses with per-person breakdown data, the Educação section displays each person's total, individual cap, deductible amount, and surplus when exceeded
