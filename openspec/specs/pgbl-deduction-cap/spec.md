# pgbl-deduction-cap Specification

## Purpose

Enforces the Brazilian IRPF 12% taxable gross annual income ceiling for Previdência Privada (PGBL) deductions whenever gross annual income is known, tracking deductible versus surplus amounts and informing taxpayers of the official social security contribution prerequisite.

## Requirements

### Requirement: Income-dependent 12% PGBL deduction ceiling
The system SHALL compute the Previdência Privada (PGBL) annual deduction ceiling as the fiscal year's configured PGBL percentage (12%) of the user's gross annual income whenever a positive gross annual income is provided for that fiscal year.

#### Scenario: PGBL contributions within the 12% ceiling
- **WHEN** gross annual income is R$ 100.000,00 and total Previdência Privada expenses are R$ 10.000,00
- **THEN** the PGBL category ceiling is R$ 12.000,00
- **AND** the deductible PGBL amount is R$ 10.000,00 with no surplus

#### Scenario: PGBL contributions exceed the 12% ceiling
- **WHEN** gross annual income is R$ 100.000,00 and total Previdência Privada expenses are R$ 15.000,00
- **THEN** the PGBL category ceiling is R$ 12.000,00
- **AND** the deductible PGBL amount is capped at R$ 12.000,00
- **AND** the non-deductible surplus is R$ 3.000,00

#### Scenario: Gross annual income not provided
- **WHEN** gross annual income is missing or zero for the fiscal year and Previdência Privada expenses total R$ 15.000,00
- **THEN** no dynamic PGBL ceiling is applied to the category
- **AND** the full R$ 15.000,00 remains counted as deductible until gross annual income is provided

### Requirement: Reactive total deductible propagation
The system SHALL automatically recalculate total deductible deductions and Modelo Completo tax simulation whenever the user saves, updates, or clears gross annual income for a fiscal year containing Previdência Privada expenses.

#### Scenario: Entering gross income updates annual summary totals and cap warnings
- **WHEN** a user with R$ 15.000,00 in Previdência Privada expenses enters R$ 100.000,00 as gross annual income
- **THEN** the annual summary total deductible amount decreases by the R$ 3.000,00 PGBL surplus
- **AND** the cap warning banner includes `"Previdência Privada"` and the surplus amount
- **AND** the Modelo Completo simulation uses the capped total deductible amount

#### Scenario: Clearing gross income removes the dynamic PGBL cap
- **WHEN** a user clears their saved gross annual income
- **THEN** the annual summary recalculates without the 12% PGBL ceiling and removes the PGBL surplus warning

### Requirement: PGBL cap and INSS prerequisite presentation
The system SHALL display deductible versus surplus PGBL values when the 12% ceiling is active, prompt the user to provide gross annual income when absent, and display the Receita Federal INSS/RPPS contribution prerequisite on the Previdência Privada summary card.

#### Scenario: PGBL card with gross income provided and cap exceeded
- **WHEN** Previdência Privada expenses exceed 12% of the entered gross annual income
- **THEN** the Previdência Privada card displays the calculated 12% ceiling (`"Teto"`), progress bar, deductible amount, and non-deductible surplus badge
- **AND** displays an informational note stating that PGBL deduction requires contribution to official social security (e.g., `"Dedução PGBL (até 12% da renda bruta tributável) exige contribuição à previdência oficial (INSS/RPPS)."`)

#### Scenario: PGBL card without gross income provided
- **WHEN** Previdência Privada expenses exist but no gross annual income has been entered for the fiscal year
- **THEN** the Previdência Privada card displays an informational hint instructing the user to enter gross annual income in the simulator to calculate the 12% PGBL ceiling
- **AND** displays the INSS/RPPS contribution prerequisite note
