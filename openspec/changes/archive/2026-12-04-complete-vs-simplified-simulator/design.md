# Design

## Context

See [proposal.md](./proposal.md) for motivation and capability boundaries.

Current codebase state relevant to this design:
- `TaxBrackets` (`lib/core/domain/models/tax_brackets.dart`) stores progressive brackets for 2023–2026 and throws `ArgumentError` in `forYear(year)` for any unmapped year. `YearSelector` allows navigating backward indefinitely and will exceed 2026 in future years, which causes `RefundSimulationCard.build()` to crash.
- `DeductionCaps` (`lib/core/domain/models/deduction_caps.dart`) stores education caps (returning `{}` for unmapped years, silently dropping the education cap) and fixed dependent deductions (falling back to `227508`). It has no simplified-discount or PGBL parameters.
- `AnnualSummaryService` (`lib/features/annual_summary/domain/annual_summary_service.dart`) runs in a background isolate via Flutter's `compute()` and applies caps from `DeductionCaps` plus the `(1 + dependentCount)` education multiplier. It does not receive gross annual income and therefore never caps `DeductionCategory.previdenciaPrivada`.
- `annualSummaryProvider` (`lib/features/annual_summary/presentation/providers/annual_summary_provider.dart`) watches expenses and dependents, not `grossAnnualIncomeProvider(year)`.
- `RefundSimulationService` (`lib/features/annual_summary/domain/refund_simulation_service.dart`) and Freezed model `RefundSimulation` (`lib/core/domain/models/refund_simulation.dart`) compute only Modelo Completo.
- `RefundSimulationCard` (`lib/features/annual_summary/presentation/widgets/refund_simulation_card.dart`) debounces gross income persistence by 500 ms and does not reset `_controller`/`_incomeInCents` in `didUpdateWidget` when `widget.fiscalYear` changes.
- All monetary values in DeduzAí are stored and computed as `int` centavos (never `double` currency), using `Riverpod` for DI and `Freezed` for immutable models.

## Goals / Non-Goals

**Goals:**
- Unify all per-fiscal-year Brazilian IRPF parameters into a single pure-Dart configuration registry that works synchronously inside background isolates and unit tests.
- Guarantee zero `ArgumentError` crashes for any past or future fiscal year, surfacing transparent fallback/provisional notices in the UI.
- Compare **Modelo Completo** vs. **Desconto Simplificado** accurately in centavos and present an unambiguous recommendation and R$ delta.
- Automatically enforce the 12% gross-annual-income PGBL cap across `AnnualSummary`, `CategorySummaryCard`, `_CapWarningBanner`, and `RefundSimulationCard`, staying consistent even during debounced income edits.
- Preserve backward compatibility with existing callers (`MonthlySummaryService`, `ExportService`, `DependentsSection`) and existing `RefundSimulation` field names.

**Non-Goals:**
- Modeling employer-specific INSS withholding or 13º salário / Rendimentos Tributáveis Exclusivamente na Fonte (simulation continues to model tax on declared taxable gross annual income).
- Persisting a user's chosen tax regime in SQLite (no Drift schema changes or migrations).
- Fetching tax tables remotely over HTTP (the registry stays offline-first, with `fromJson` support only if needed later).
- Modeling VGBL vs. PGBL plan types per expense (all `previdenciaPrivada` expenses are treated as PGBL deductible contributions per DeduzAí's existing category taxonomy).
- Implementing 2026 Lei 15.270/2025 progressive monthly exemption reduction curve until official Receita Federal annual declaration rules (DIRPF 2027) are published; 2026 uses explicit provisional config flagged `isProvisional: true`.

## Decisions

### 1. Single Pure-Dart Fiscal-Year Tax Registry (`FiscalYearTaxConfig`)

Introduce `lib/core/domain/models/fiscal_year_tax_config.dart` defining:
- `FiscalYearTaxConfig`: immutable value object holding `year`, `brackets` (`List<TaxBracket>`), `categoryCapsInCents` (`Map<DeductionCategory, int?>`), `dependentDeductionInCents`, `simplifiedDiscountRatePercent` (`20.0`), `simplifiedDiscountCapInCents` (`1675434` = R$ 16.754,34), `pgblMaxRatePercent` (`12.0`), and `isProvisional` (`bool`).
- `TaxConfigResolution`: holds `config`, `requestedYear`, `effectiveYear` (`config.year`), `bool get isFallback => requestedYear != effectiveYear`, and `bool get isProvisional => config.isProvisional`.
- `FiscalYearTaxConfig.resolve(int year)`:
  1. Exact year match → returns `TaxConfigResolution(config: exact, requestedYear: year)`.
  2. `year > latestConfiguredYear` → falls back to latest configured year.
  3. `year < earliestConfiguredYear` → falls back to earliest configured year.
  4. Any gap between configured years → falls back to the nearest earlier configured year.
- `FiscalYearTaxConfig.forExactYear(int year)` returns `FiscalYearTaxConfig?` for callers or tests needing strict existence checks.

**Configured years (2023–2026):**
- `2023` & `2024`: retain verified progressive brackets; standardize education cap to R$ 3.561,50 (`356150` centavos — official Receita Federal ceiling since 2015, correcting the previous `350000` placeholder in 2023/2024), dependent deduction R$ 2.275,08 (`227508`), simplified discount 20% capped at R$ 16.754,34 (`1675434`), PGBL rate 12%.
- `2025`: dedicated explicit entry (`isProvisional: false`), verifying annual brackets against official Receita Federal DIRPF 2026 (ano-calendário 2025, Lei 15.191/2025) values during implementation; education R$ 3.561,50, dependent R$ 2.275,08, simplified discount 20% capped at R$ 16.754,34, PGBL 12%.
- `2026`: dedicated explicit entry marked `isProvisional: true`, carrying the latest official progressive table and ceilings until Receita Federal publishes final DIRPF 2027 annual declaration tables.

**Backward-compatible facades:**
- `TaxBrackets` and `DeductionCaps` become thin facades delegating to `FiscalYearTaxConfig.resolve(year)`.
- `TaxBrackets.forYear(year)` and `TaxBrackets.computeTaxInCents(income, year)` no longer throw `ArgumentError`; they resolve via `FiscalYearTaxConfig.resolve(year)`.
- `DeductionCaps.forYear(year)` resolves via `FiscalYearTaxConfig.resolve(year)` (fixing the existing silent bug where unconfigured years returned `{}` and removed the education cap).
- `DeductionCaps` also exposes `simplifiedDiscountCapFor(year)`, `simplifiedDiscountRateFor(year)`, and `pgblRateFor(year)`.

**Alternatives considered:**
- *Bundled JSON asset (`assets/tax_config.json`) loaded via `rootBundle`*: Rejected because `AnnualSummaryService.computeAsync` executes in a background isolate (`compute`) and unit tests run without `TestWidgetsFlutterBinding`. Passing parsed JSON across isolates and making every consumer async adds complexity for static annual data that changes once per year. Keeping a pure-Dart `const` map keeps all calculations synchronous and zero-overhead while still externalizing parameters from business logic.
- *Keeping `TaxBrackets.forYear` throwing and catching `ArgumentError` in the UI*: Rejected because `DeductionCaps.forYear` and `AnnualSummaryService` also depend on year config; centralizing fallback in `FiscalYearTaxConfig.resolve` guarantees consistent parameters across summary, PGBL cap, and refund simulator.

### 2. Extending `RefundSimulation` & `RefundSimulationService` for Complete vs. Simplified Comparison

Define `enum TaxRegime { complete, simplified, tie }` in `lib/core/domain/models/refund_simulation.dart`.

Extend the existing Freezed `RefundSimulation` model while keeping all current Modelo Completo field names unchanged:
- Existing Modelo Completo fields: `grossIncomeInCents`, `totalDeductibleInCents`, `taxableBaseInCents`, `taxWithoutDeductionsInCents`, `taxWithDeductionsInCents`, `estimatedRefundInCents`, `effectiveRatePercent`.
- New Desconto Simplificado fields:
  - `simplifiedDiscountInCents` = `((grossIncomeInCents * rate / 100).round()).clamp(0, simplifiedCapInCents)`
  - `simplifiedDiscountCapInCents` (from resolved config, for display in details)
  - `simplifiedTaxableBaseInCents` = `(grossIncomeInCents - simplifiedDiscountInCents).clamp(0, grossIncomeInCents)`
  - `simplifiedTaxInCents` = `TaxBrackets.computeTaxInCents(simplifiedTaxableBaseInCents, fiscalYear)`
  - `simplifiedEstimatedRefundInCents` = `taxWithoutDeductionsInCents - simplifiedTaxInCents`
  - `simplifiedEffectiveRatePercent` = `grossIncomeInCents > 0 ? round2(simplifiedTaxInCents / grossIncomeInCents * 100) : 0.0`
- New comparison & config resolution fields:
  - `recommendedRegime` (`TaxRegime`): `complete` when `taxWithDeductionsInCents < simplifiedTaxInCents`, `simplified` when `simplifiedTaxInCents < taxWithDeductionsInCents`, `tie` when equal.
  - `savingsDeltaInCents` (`int`, always `>= 0`): `(simplifiedTaxInCents - taxWithDeductionsInCents).abs()`.
  - `requestedFiscalYear` (`int`), `effectiveFiscalYear` (`int`), `isFallbackTaxTable` (`bool`), `isProvisionalTaxTable` (`bool`).

**Rounding convention:** All percentage-to-centavos conversions use integer-centavo input multiplied by rate and `.round()` (`(grossIncomeInCents * ratePercent / 100).round()`), matching the existing rounding convention in `TaxBrackets.computeTaxInCents`. Effective rates are rounded to 2 decimal places (`double.parse(rate.toStringAsFixed(2))`).

**Alternatives considered:**
- *Separate `RegimeComparison` wrapper object*: Considered, but `RefundSimulation` is only produced by `RefundSimulationService.simulate` and consumed by `RefundSimulationCard` and its unit tests. Extending `RefundSimulation` in place keeps existing field names and tests working without duplicating model boilerplate.

### 3. PGBL 12% Deduction Ceiling in `AnnualSummaryService` and Reactive Provider Wiring

- Add optional `int? grossIncomeInCents` parameter to `AnnualSummaryService.computeSync` and `AnnualSummaryService.computeAsync` (updating `_computeInIsolate`'s record tuple to `(List<Expense>, int, int, int?)`).
- Because `grossIncomeInCents` defaults to `null`, `MonthlySummaryService` and existing unit tests require zero breaking changes.
- In `computeSync`:
  - Resolve `config = FiscalYearTaxConfig.resolve(fiscalYear).config`.
  - When `grossIncomeInCents != null && grossIncomeInCents > 0`, compute `pgblCap = (grossIncomeInCents * config.pgblMaxRatePercent / 100).round()` and set `caps[DeductionCategory.previdenciaPrivada] = pgblCap`.
  - The existing per-category loop automatically populates `capInCents`, `deductibleInCents`, and `surplusInCents` on the `CategorySummary` for `DeductionCategory.previdenciaPrivada`, which automatically updates `AnnualSummary.totalDeductibleInCents`, `HeroSummaryHeader`, `_CapWarningBanner`, and `CategorySummaryCard`'s progress bar and surplus badge.
- Update `annualSummaryProvider(year)` to watch `grossAnnualIncomeProvider(year)` (`final grossIncome = ref.watch(grossAnnualIncomeProvider(year)).value;`) and pass `grossIncomeInCents: grossIncome` to `service.computeAsync(...)`.
- **Live debounce consistency in `RefundSimulationCard`:** Pass `AnnualSummary summary` (instead of only `totalDeductibleInCents` and `fiscalYear`) to `RefundSimulationCard`. Before calling `RefundSimulationService.simulate`, compute the live `effectiveTotalDeductibleInCents` for the currently typed `_incomeInCents` by adjusting any `previdenciaPrivada` category summary using the live 12% cap (removing the persisted PGBL deductible and adding `rawPgbl.clamp(0, livePgblCap)`). This prevents any stale-cap flicker during the 500 ms debounce window before `grossAnnualIncomeProvider` refreshes.

**Alternatives considered:**
- *Applying PGBL cap only inside `RefundSimulationService`*: Rejected because `HeroSummaryHeader`, `CategorySummaryCard`, `_CapWarningBanner`, and PDF export all read `AnnualSummary.totalDeductibleInCents` and `CategorySummary.surplusInCents`. Applying the cap in `AnnualSummaryService` keeps the entire app consistent from one source of truth.
- *Adding a `hasGrossIncome` boolean to `CategorySummary`*: Unnecessary because for `DeductionCategory.previdenciaPrivada`, `capInCents == null` uniquely indicates that gross annual income is not yet provided (every positive gross income produces a non-null `capInCents`).

### 4. Presentation Updates (`RefundSimulationCard` & `CategorySummaryCard`)

**`RefundSimulationCard`:**
- Add `didUpdateWidget`: when `oldWidget.fiscalYear != widget.fiscalYear`, cancel `_debounce`, clear `_controller`, set `_incomeInCents = null`, and reset `_hasSeededFromProvider = false` so the newly selected year's income is loaded cleanly.
- Track `_hasSeededFromProvider` so clearing the text field does not immediately re-seed the old persisted value before the 500 ms debounce clears it.
- Render sections when `simulation != null`:
  1. Optional notice banner if `isFallbackTaxTable` or `isProvisionalTaxTable`.
  2. Recommendation highlight banner with regime label (`"Modelo Completo recomendado"`, `"Desconto Simplificado recomendado"`, or `"Mesmo resultado nos dois modelos"`) and BRL savings delta.
  3. Two-column side-by-side comparison tiles for `"Modelo Completo"` and `"Desconto Simplificado"` highlighting the winning model with a `"Melhor"` badge and showing deduction/discount applied, estimated tax, and estimated savings.
  4. Expandable `"Ver detalhes"` section listing `IR sem deduções` and per-regime taxable base, simplified ceiling, and effective rate.

**`CategorySummaryCard`:**
- When `summary.category == DeductionCategory.previdenciaPrivada`:
  - If `summary.capInCents == null`, show an informational hint box: `"Informe sua renda bruta anual no simulador para calcular o teto de 12% do PGBL."`
  - Always show a subtle informational footnote for the statutory prerequisite: `"Dedução PGBL (até 12% da renda bruta tributável) exige contribuição à previdência oficial (INSS/RPPS)."`
  - When `summary.capInCents != null`, the existing progress bar, `"Teto: R$ ..."`, `"Dedutível"`, and `"Teto atingido — excedente de R$ ... não dedutível"` badge automatically render PGBL deductible vs. surplus amounts.

## Risks / Trade-offs

- **[2025/2026 official Receita Federal table changes]** → 2025 (Lei 15.191/2025) and 2026 (Lei 15.270/2025) statutory rules evolve across legislative updates. Mitigation: externalize all parameters in `FiscalYearTaxConfig`, verify 2025 official DIRPF 2026 values from Receita Federal before finalizing constants, mark 2026 `isProvisional: true`, and display a clear provisional notice in the UI.
- **[Existing `tax_brackets_test.dart` expects `ArgumentError` on year 2020]** → Changing `TaxBrackets.forYear` to fall back gracefully alters that assertion. Mitigation: explicitly update `tax_brackets_test.dart` to test fallback resolution (e.g., year 2020 resolving to 2023, year 2030 resolving to 2026) and test `FiscalYearTaxConfig.forExactYear(2020) == null` for strict lookup coverage.
- **[`annualSummaryProvider` recomputes when gross income changes]** → Watching `grossAnnualIncomeProvider(year)` triggers an isolate recomputation after the 500 ms debounce. Mitigation: computation is already offloaded to a background isolate via `compute()`, and 500 ms debounce prevents recomputing on every keystroke.
- **[Users with VGBL or without INSS contribution registering `previdenciaPrivada`]** → DeduzAí does not separate PGBL vs. VGBL or verify INSS status in DB. Mitigation: display the clear Receita Federal INSS/RPPS prerequisite footnote on the Previdência Privada card so users understand deductibility eligibility.
- **[Freezed codegen drift]** → Adding fields to `RefundSimulation` requires regenerating `refund_simulation.freezed.dart`. Mitigation: include `dart run build_runner build --delete-conflicting-outputs` and `flutter analyze` as explicit verification steps in `tasks.md`.

## Migration Plan

No database schema or user-data migration is required. Existing `gross_annual_income_<year>` values in `app_settings` and existing `expenses` rows work out of the box. Rollback is a standard code revert since no persisted data format changes.
