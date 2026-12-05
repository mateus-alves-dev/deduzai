# tax-regime-comparison Specification

## Purpose

Compares Brazilian IRPF Modelo Completo against Desconto Simplificado for a given fiscal year and gross annual income, recommending the filing regime that minimizes tax owed and showing the savings difference in R$.

## Requirements

### Requirement: Complete model tax calculation
The system SHALL compute Modelo Completo taxable base, tax owed, estimated tax savings versus no deductions, and effective tax rate using the user's total deductible amount and the progressive tax brackets for the fiscal year, clamping taxable base at zero.

#### Scenario: High income with itemized deductions
- **WHEN** gross annual income is R$ 100.000,00 and total deductible expenses for Modelo Completo are R$ 20.000,00 in a supported fiscal year
- **THEN** the system calculates Modelo Completo taxable base as R$ 80.000,00
- **AND** calculates Modelo Completo tax owed from the progressive table for that taxable base
- **AND** calculates estimated savings as tax without deductions minus Modelo Completo tax owed

#### Scenario: Deductions exceed gross annual income
- **WHEN** total deductible expenses exceed gross annual income
- **THEN** the system clamps Modelo Completo taxable base to R$ 0,00 and computes R$ 0,00 tax owed

#### Scenario: Zero gross annual income
- **WHEN** gross annual income is zero
- **THEN** the system computes R$ 0,00 for taxable base, tax owed, savings, and 0.00% for effective rate in both regimes

### Requirement: Simplified discount tax calculation
The system SHALL compute Desconto Simplificado using the fiscal year's configured simplified discount percentage of taxable gross annual income capped at the fiscal year's Receita Federal annual ceiling, replacing all itemized and dependent deductions.

#### Scenario: Gross income below simplified ceiling threshold
- **WHEN** gross annual income is R$ 50.000,00 and the fiscal year simplified discount is 20% capped at R$ 16.754,34
- **THEN** the system computes the simplified discount as R$ 10.000,00 (20% of gross income)
- **AND** computes the simplified taxable base as R$ 40.000,00

#### Scenario: Gross income above simplified ceiling threshold
- **WHEN** gross annual income is R$ 100.000,00 and the fiscal year simplified discount is 20% capped at R$ 16.754,34
- **THEN** the system caps the simplified discount at R$ 16.754,34
- **AND** computes the simplified taxable base as R$ 83.245,66

#### Scenario: Simplified discount ignores itemized deductions and dependents
- **WHEN** a user has R$ 25.000,00 in itemized expenses and two dependents with gross annual income of R$ 100.000,00
- **THEN** the simplified discount calculation uses only 20% of gross annual income up to the annual ceiling and does not add itemized expenses or dependent deductions

### Requirement: Regime recommendation and savings delta
The system SHALL compare tax owed under Modelo Completo and Desconto Simplificado, identify the recommended filing regime, and calculate the non-negative savings difference in centavos between the two models.

#### Scenario: Complete model yields lower tax
- **WHEN** Modelo Completo tax owed is lower than Desconto Simplificado tax owed
- **THEN** the system recommends Modelo Completo
- **AND** sets the savings delta to simplified tax owed minus complete tax owed

#### Scenario: Simplified model yields lower tax
- **WHEN** Desconto Simplificado tax owed is lower than Modelo Completo tax owed
- **THEN** the system recommends Desconto Simplificado
- **AND** sets the savings delta to complete tax owed minus simplified tax owed

#### Scenario: Both models yield equal tax
- **WHEN** Modelo Completo tax owed equals Desconto Simplificado tax owed (including when both result in R$ 0,00 tax)
- **THEN** the system reports an equivalent outcome (tie) with a savings delta of R$ 0,00

### Requirement: Comparison presentation in the simulator UI
The system SHALL display the recommended filing model, the R$ advantage over the alternative model, a side-by-side comparison of Modelo Completo and Desconto Simplificado, and expandable breakdown details in Brazilian Portuguese once gross annual income is entered.

#### Scenario: Complete model is recommended in the UI
- **WHEN** the user enters gross annual income and Modelo Completo yields greater tax savings
- **THEN** the simulator displays a recommendation banner stating `"Modelo Completo recomendado"` with the advantage amount formatted in BRL (e.g., `"Economia de R$ X a mais que o Simplificado"`)
- **AND** displays side-by-side metrics (deduction/discount applied, estimated tax, and savings) for `"Modelo Completo"` and `"Desconto Simplificado"`

#### Scenario: Simplified model is recommended in the UI
- **WHEN** the user enters gross annual income and Desconto Simplificado yields greater tax savings
- **THEN** the simulator displays a recommendation banner stating `"Desconto Simplificado recomendado"` with the advantage amount formatted in BRL (e.g., `"Economia de R$ X a mais que o Completo"`)
- **AND** displays side-by-side metrics for both regimes

#### Scenario: Tie between regimes in the UI
- **WHEN** both models produce the exact same estimated tax
- **THEN** the simulator displays a neutral banner indicating equivalent results (e.g., `"Mesmo resultado nos dois modelos"`) with no false advantage claimed

#### Scenario: Switching fiscal years reloads year-specific income
- **WHEN** the user switches the selected fiscal year while viewing the simulator
- **THEN** the simulator clears the previous year's displayed gross income input and loads the persisted gross annual income (if any) for the newly selected fiscal year
