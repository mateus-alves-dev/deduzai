# tax-readiness-audit Specification

## Purpose

Evaluates a taxpayer's recorded expenses, attached receipts, and recurring expense templates for a selected Brazilian fiscal year to identify common Receita Federal *malha fina* risks and guide one-tap remediation before filing the annual income tax return.

## Requirements

### Requirement: Fiscal-year audit scope
The system SHALL scope each tax readiness audit strictly to non-deleted expenses dated within the selected calendar fiscal year (January 1 through December 31) and active, non-deleted recurring expense templates with due occurrences inside that fiscal year.

#### Scenario: Expenses from other fiscal years are excluded
- **WHEN** a user runs the audit for fiscal year 2025 while the database also contains expenses from 2024 and 2026
- **THEN** only non-deleted expenses dated in 2025 are evaluated and counted in the 2025 audit report

#### Scenario: Soft-deleted expenses are excluded
- **WHEN** an expense from the selected fiscal year has been soft-deleted
- **THEN** the audit SHALL ignore that expense across all checks and score calculations

### Requirement: Missing or inaccessible receipt detection
The system SHALL flag every audited expense in the selected fiscal year that has no attached receipt or whose attached receipt file cannot be found on local storage.

#### Scenario: Expense has no attached receipt
- **WHEN** an expense in the selected fiscal year has no associated receipt record and no stored receipt path
- **THEN** the audit flags the expense as missing a receipt with reason indicating no receipt is attached

#### Scenario: Attached receipt file is missing on disk
- **WHEN** an expense has an associated receipt path recorded in the database, but no file exists at that path on local storage
- **THEN** the audit flags the expense as missing a receipt with reason indicating the file is missing from storage

#### Scenario: Expense has at least one accessible receipt file
- **WHEN** an expense has one or more associated receipt paths and at least one file exists on local storage
- **THEN** the audit does not flag the expense for missing a receipt

### Requirement: Provider identification check for Saúde and Educação
The system SHALL flag every audited expense in the `Saúde` or `Educação` category that is missing a non-blank CNPJ or a non-blank beneficiary/provider name, while exempting all other deduction categories from this check.

#### Scenario: Saúde expense missing CNPJ
- **WHEN** an audited `Saúde` expense has a beneficiary name filled in but a null or whitespace-only CNPJ
- **THEN** the audit flags the expense as missing provider identification and indicates CNPJ is missing

#### Scenario: Educação expense missing beneficiary name
- **WHEN** an audited `Educação` expense has a CNPJ filled in but a null or whitespace-only beneficiary name
- **THEN** the audit flags the expense as missing provider identification and indicates beneficiary/provider name is missing

#### Scenario: Saúde expense missing both CNPJ and beneficiary
- **WHEN** an audited `Saúde` expense has neither CNPJ nor beneficiary name filled in
- **THEN** the audit flags the expense once as missing provider identification and indicates both fields are missing

#### Scenario: Complete Saúde or Educação expense passes
- **WHEN** an audited `Saúde` or `Educação` expense has both a non-blank CNPJ and a non-blank beneficiary name
- **THEN** the audit does not flag the expense for missing provider identification

#### Scenario: Non-Saúde and non-Educação categories are exempt
- **WHEN** an audited expense belongs to `Pensão Alimentícia`, `Previdência Privada`, `Dependentes`, `Previdência Social (INSS)`, `Doações Incentivadas`, or `Livro-Caixa` with null CNPJ and beneficiary
- **THEN** the audit does not flag the expense for missing provider identification

### Requirement: Pending recurring expense detection
The system SHALL flag each active, non-deleted recurring expense template that has one or more unconfirmed occurrences due within the selected fiscal year on or before the audit evaluation date.

#### Scenario: Active template with overdue occurrences in selected fiscal year
- **WHEN** an active recurring template has a next due date inside the selected fiscal year on or before the evaluation date
- **THEN** the audit flags the template as a pending recurring expense and reports the count of unconfirmed due occurrences within that fiscal year

#### Scenario: Past fiscal year caps evaluation at December 31
- **WHEN** the user audits a past fiscal year (e.g., 2025 evaluated in March 2026) and an active monthly template has its next due date in November 2025
- **THEN** the audit counts only the unconfirmed occurrences falling in 2025 (November and December 2025) and excludes occurrences in 2026

#### Scenario: Future due date or inactive template is not flagged
- **WHEN** a recurring template is inactive, soft-deleted, or has its next due date strictly after the evaluation date or outside the selected fiscal year
- **THEN** the audit does not flag that template

### Requirement: Potential duplicate expense detection
The system SHALL detect and group sets of two or more audited expenses in the selected fiscal year that share the exact same calendar date (year, month, and day), exact amount in centavos, and deduction category.

#### Scenario: Two matching expenses on the same calendar day
- **WHEN** two non-deleted expenses in the selected fiscal year have the same calendar day (even with different timestamps), the same amount in centavos, and the same category
- **THEN** the audit reports them together as one potential duplicate group containing both expenses

#### Scenario: Three matching expenses form a single group
- **WHEN** three non-deleted expenses share the same calendar day, amount in centavos, and category
- **THEN** the audit reports a single potential duplicate group containing all three expenses rather than separate pairwise findings

#### Scenario: Expenses differing by date, amount, or category are not flagged
- **WHEN** two expenses share the same amount and category on different calendar days, or share the same date and category with different amounts, or share the same date and amount in different categories
- **THEN** the audit does not flag them as potential duplicates

### Requirement: Readiness score calculation
The system SHALL compute an integer readiness score clamped between 0 and 100 inclusive that reflects the proportion of evaluated compliance checks passed across the selected fiscal year's expenses and recurring templates.

#### Scenario: All checks pass with expenses present
- **WHEN** a fiscal year has at least one audited expense and zero findings across all four audit checks
- **THEN** the audit computes a readiness score of 100 and marks the fiscal year as ready

#### Scenario: Findings reduce readiness score proportionally
- **WHEN** a fiscal year has audited expenses and one or more findings across the four audit checks
- **THEN** the audit computes a deterministic score strictly less than 100, proportional to passed checks versus total evaluated checks, never below 0

#### Scenario: Multiple issues on the same expense remain bounded
- **WHEN** a single expense simultaneously lacks a receipt, lacks CNPJ and beneficiary, and belongs to a duplicate group
- **THEN** the readiness score remains clamped within 0 to 100

#### Scenario: Fiscal year with no expenses and no pending recurrences
- **WHEN** the selected fiscal year has zero expenses and zero pending recurring templates
- **THEN** the audit report indicates an empty state with zero issues rather than a failing compliance warning

### Requirement: Annual summary readiness card
The Annual Summary screen SHALL render a "Pronto para o IR?" readiness card for the selected fiscal year displaying the readiness score, a visual progress indicator, a summary of issue counts, and an entry point to open the full audit detail view.

#### Scenario: Card displays active issues on Annual Summary
- **WHEN** the user views the Annual Summary screen for a fiscal year with detected audit issues
- **THEN** the "Pronto para o IR?" card displays the percentage readiness score, a progress indicator reflecting that score, the total count of pending issues, and a clear action to inspect details

#### Scenario: Card displays ready state when score is 100%
- **WHEN** the user views the Annual Summary screen for a fiscal year with expenses and zero audit issues
- **THEN** the "Pronto para o IR?" card displays 100% readiness with a positive confirmation state (e.g., "Tudo pronto para o IR") while still allowing the user to view the checklist

#### Scenario: Card updates reactively on year switch or data change
- **WHEN** the user selects a different fiscal year or returns after fixing an expense or registering a pending recurrence
- **THEN** the readiness card recomputes and reflects the updated score and issue counts automatically without requiring manual refresh

#### Scenario: Pending recurring expenses surface even with zero logged expenses
- **WHEN** the selected fiscal year has zero logged expenses but has one or more pending recurring expenses due in that year
- **THEN** the Annual Summary screen still surfaces the pending recurring readiness alert so the taxpayer can register them

### Requirement: Audit detail view and one-tap remediation links
The system SHALL provide a dedicated Tax Readiness Audit detail view organized into the four compliance check categories where every flagged item and applicable category offers a one-tap action to inspect or fix the issue.

#### Scenario: One-tap deep link to fix a flagged expense
- **WHEN** the user taps a flagged expense under missing receipts, incomplete Saúde/Educação provider info, or potential duplicates in the audit detail view
- **THEN** the app navigates directly to that expense's edit screen (`/expenses/:id`) so the user can attach a receipt, fill in CNPJ/beneficiary, or remove a duplicate

#### Scenario: One-tap filtered search for missing receipts
- **WHEN** the user taps the bulk filter action ("Ver na busca") on the missing-receipts section in the audit detail view
- **THEN** the app opens the search screen (`/search`) pre-filtered to the selected fiscal year (January 1 to December 31) and expenses without receipts

#### Scenario: One-tap action for pending recurring expenses
- **WHEN** the user taps a pending recurring expense item or the register-pending action in the audit detail view
- **THEN** the app opens the recurring expense registration workflow or recurring expenses management screen (`/recurring`) so the user can confirm pending occurrences

#### Scenario: Passing audit categories show clear confirmation
- **WHEN** one or more of the four audit categories has zero issues in the audit detail view
- **THEN** that category remains visible in the checklist with a passing indicator so the user has full confidence in what was checked
