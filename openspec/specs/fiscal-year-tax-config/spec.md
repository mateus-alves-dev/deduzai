# fiscal-year-tax-config Specification

## Purpose

Externalizes Brazilian IRPF fiscal-year tax parameters—progressive tax brackets, category deduction ceilings, dependent deduction, simplified discount rate and ceiling, and PGBL rate—into a single year-indexed configuration supporting 2023–2026 rules and graceful fallback for unconfigured or future fiscal years.

## Requirements

### Requirement: Unified per-fiscal-year tax parameters
The system SHALL store progressive tax brackets, per-category deduction ceilings, per-dependent fixed deduction, simplified discount percentage and annual ceiling, and PGBL maximum deduction percentage as structured configuration data indexed by fiscal year rather than hardcoding them in calculation logic.

#### Scenario: Configured fiscal year supplies all required parameters
- **WHEN** tax parameters are requested for fiscal years 2023, 2024, 2025, or 2026
- **THEN** the system returns the progressive tax brackets, education annual ceiling, fixed per-dependent deduction, simplified discount rate (20%) and annual ceiling (e.g., R$ 16.754,34 for 2024/2025), and PGBL cap rate (12%) for that fiscal year

#### Scenario: Updating a new fiscal year requires only adding configuration data
- **WHEN** Receita Federal publishes revised tables or ceilings for a new fiscal year
- **THEN** adding a new year entry to the fiscal-year configuration makes the new brackets, education cap, dependent deduction, simplified ceiling, and PGBL rate active across summary and simulation calculations without changing calculation formulas

### Requirement: 2025 and 2026 fiscal-year parameter support
The system SHALL include explicit configuration entries for fiscal years 2025 and 2026, marking entries whose Receita Federal annual declaration rules are not yet finalized as provisional so the UI can inform the user transparently.

#### Scenario: Fiscal year 2025 parameters resolved
- **WHEN** calculations run for fiscal year 2025
- **THEN** the system uses the configured 2025 progressive brackets, education ceiling (R$ 3.561,50), dependent deduction (R$ 2.275,08), simplified discount (20% capped at R$ 16.754,34), and PGBL cap rate (12%)

#### Scenario: Provisional fiscal year flagged for user disclosure
- **WHEN** calculations run for a configured fiscal year marked as provisional (such as 2026 before final Receita Federal annual tables are confirmed)
- **THEN** the resolved parameter metadata indicates the table is provisional
- **AND** the simulator displays a non-blocking Brazilian Portuguese notice indicating the simulation uses provisional parameters

### Requirement: Graceful fallback for unconfigured and future fiscal years
The system SHALL resolve any unconfigured past or future fiscal year to the nearest configured fiscal year (latest configured year for future years, earliest configured year for older years) instead of throwing an unhandled error during tax or summary calculation.

#### Scenario: Future unconfigured fiscal year falls back to latest configured year
- **WHEN** a user runs a simulation or views the annual summary for fiscal year 2028 when 2026 is the latest configured year
- **THEN** the system does not throw an exception
- **AND** resolves tax brackets, category ceilings (including education), dependent deduction, simplified discount ceiling, and PGBL rate from 2026
- **AND** marks the resolution as a fallback with requested year 2028 and effective year 2026

#### Scenario: Past unconfigured fiscal year falls back to earliest configured year
- **WHEN** a user runs a simulation or views the annual summary for fiscal year 2021 when 2023 is the earliest configured year
- **THEN** the system does not throw an exception
- **AND** resolves all parameters from 2023 and marks the resolution as a fallback with effective year 2023

#### Scenario: UI displays fallback disclaimer for unconfigured fiscal year
- **WHEN** the simulator runs with fallback fiscal-year parameters (effective year differs from requested year)
- **THEN** the simulator renders the comparison normally without crashing
- **AND** displays a clear informational notice in Brazilian Portuguese naming both the requested year and the reference year used (e.g., `"Tabela de IRPF de 2028 ainda não disponível. Simulação estimada com parâmetros de 2026."`)
