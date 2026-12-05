# Proposal

## Why

DeduzAí currently simulates income tax refunds assuming every user files the Brazilian IRPF **Modelo Completo**, without comparing it against the **Desconto Simplificado** (20% of taxable gross income up to the Receita Federal annual ceiling). As a result, taxpayers cannot tell whether tracking itemized deductions actually beats the simplified discount—or by how much in R$. At the same time, **Previdência Privada (PGBL)** expenses are currently summed without applying the statutory 12% gross-income ceiling, and selecting an unconfigured or future fiscal year throws an unhandled `ArgumentError` from `TaxBrackets.forYear`.

## What Changes

- Add side-by-side **Modelo Completo** vs. **Desconto Simplificado** calculation to `RefundSimulationService` and `RefundSimulation`, computing taxable base, tax owed, estimated savings, and effective rate for both regimes, plus the recommended regime and savings delta in centavos.
- Redesign `RefundSimulationCard` to display the recommended regime banner (e.g., `"Modelo Completo recomendado"`, `"Desconto Simplificado recomendado"`, or `"Empate entre os modelos"`), the advantage in R$, a side-by-side comparison of both regimes, and expandable details, while fixing fiscal-year state reset when switching years via `YearSelector`.
- Apply the **PGBL (Previdência Privada)** 12% gross-annual-income deduction cap automatically in `AnnualSummaryService` and `annualSummaryProvider` whenever the user has entered gross annual income for the fiscal year, computing deductible and surplus amounts and reflecting them in `AnnualSummary`, `HeroSummaryHeader`, `CategorySummaryCard`, `_CapWarningBanner`, and `RefundSimulationCard`.
- Display PGBL guidance on `CategorySummaryCard`: inform the user when gross income is needed to calculate the 12% cap, show deductible vs. surplus once capped, and note the Receita Federal prerequisite of contributing to official social security (INSS/RPPS).
- Externalize and unify per-fiscal-year IRPF tax parameters (progressive brackets, category caps, dependent deduction, simplified discount rate and annual ceiling, and PGBL rate) in a dedicated fiscal-year configuration registry covering 2023–2026 rules.
- Replace hard crashes on unconfigured or future fiscal years with graceful fallback resolution to the nearest configured fiscal year (reporting fallback/provisional metadata so the UI shows a clear Portuguese disclaimer instead of crashing with `ArgumentError`).

## Capabilities

### New Capabilities
- `tax-regime-comparison`: Side-by-side Brazilian IRPF simulation comparing Modelo Completo and Desconto Simplificado, determining the recommended filing model, R$ savings delta, and detailed tax metrics.
- `pgbl-deduction-cap`: Income-dependent 12% annual deduction ceiling for Previdência Privada (PGBL) expenses, including deductible vs. surplus calculation, reactive integration with gross annual income, and INSS/RPPS prerequisite disclosure.
- `fiscal-year-tax-config`: Externalized per-fiscal-year IRPF parameter registry (progressive brackets, deduction caps, simplified discount ceiling, PGBL rate) with 2025/2026 support and graceful fallback resolution for unconfigured or future fiscal years.

### Modified Capabilities
<!-- No existing specs in openspec/specs/ -->

## Impact

- **Core Domain Models**: `lib/core/domain/models/fiscal_year_tax_config.dart` (new unified config registry), `lib/core/domain/models/tax_brackets.dart`, `lib/core/domain/models/deduction_caps.dart`, `lib/core/domain/models/refund_simulation.dart` (Freezed model + `.freezed.dart` regeneration), `lib/core/domain/models/annual_summary.dart`.
- **Annual Summary Domain & Providers**: `lib/features/annual_summary/domain/refund_simulation_service.dart`, `lib/features/annual_summary/domain/annual_summary_service.dart`, `lib/features/annual_summary/presentation/providers/annual_summary_provider.dart`.
- **Annual Summary Presentation**: `lib/features/annual_summary/presentation/widgets/refund_simulation_card.dart`, `lib/features/annual_summary/presentation/widgets/category_summary_card.dart`, `lib/features/annual_summary/presentation/screens/annual_summary_screen.dart`.
- **Tests**: Unit tests for fiscal-year tax config & fallback (`test/core/domain/models/tax_brackets_test.dart`, new config/caps tests), `RefundSimulationService` complete vs. simplified comparison (`test/features/annual_summary/domain/refund_simulation_service_test.dart`), `AnnualSummaryService` PGBL 12% cap, and widget tests for `RefundSimulationCard` and `CategorySummaryCard`.
- **Code Generation**: Requires running `dart run build_runner build --delete-conflicting-outputs` after modifying Freezed/Riverpod annotated files.
- **No Database Migration**: Reuses existing `app_settings` (`gross_annual_income_<year>`) and `expenses` tables; no Drift schema changes required.
