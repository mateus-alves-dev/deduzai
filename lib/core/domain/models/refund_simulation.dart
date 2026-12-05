import 'package:freezed_annotation/freezed_annotation.dart';

part 'refund_simulation.freezed.dart';

/// Recommended Brazilian IRPF filing regime from a tax comparison.
enum TaxRegime {
  /// Modelo Completo (itemized deductions + dependents) yields lower tax.
  complete,

  /// Desconto Simplificado (20% up to annual ceiling) yields lower tax.
  simplified,

  /// Both regimes yield the exact same estimated tax.
  tie,
}

/// Result of the side-by-side Brazilian IRPF refund simulation comparing
/// Modelo Completo and Desconto Simplificado.
///
/// All monetary values are in centavos (int).
@freezed
abstract class RefundSimulation with _$RefundSimulation {
  const factory RefundSimulation({
    /// Gross annual income declared by the user (centavos).
    required int grossIncomeInCents,

    /// Total deductible amount applied in Modelo Completo (centavos).
    required int totalDeductibleInCents,

    /// Modelo Completo taxable base = max(0, gross - deductible) (centavos).
    required int taxableBaseInCents,

    /// Income tax calculated on gross income without any deductions (centavos).
    required int taxWithoutDeductionsInCents,

    /// Income tax owed under Modelo Completo (centavos).
    required int taxWithDeductionsInCents,

    /// Estimated savings under Modelo Completo = taxWithout - taxWith
    /// (centavos).
    required int estimatedRefundInCents,

    /// Effective tax rate under Modelo Completo as a percentage (e.g. 11.15).
    required double effectiveRatePercent,

    /// Discount applied under Desconto Simplificado (centavos).
    required int simplifiedDiscountInCents,

    /// Configured Receita Federal annual ceiling for Desconto Simplificado
    /// (centavos).
    required int simplifiedDiscountCapInCents,

    /// Desconto Simplificado taxable base = max(0, gross - simplifiedDiscount)
    /// (centavos).
    required int simplifiedTaxableBaseInCents,

    /// Income tax owed under Desconto Simplificado (centavos).
    required int simplifiedTaxInCents,

    /// Estimated savings under Desconto Simplificado =
    /// taxWithout - simplifiedTax (centavos).
    required int simplifiedEstimatedRefundInCents,

    /// Effective tax rate under Desconto Simplificado as a percentage.
    required double simplifiedEffectiveRatePercent,

    /// Recommended filing regime minimizing tax owed.
    required TaxRegime recommendedRegime,

    /// Non-negative tax savings difference between the two regimes (centavos).
    required int savingsDeltaInCents,

    /// Fiscal year originally requested for simulation.
    required int requestedFiscalYear,

    /// Effective fiscal year whose tax table was applied.
    required int effectiveFiscalYear,

    /// Whether parameters came from a nearest-year fallback.
    required bool isFallbackTaxTable,

    /// Whether the effective fiscal-year tax table is marked provisional.
    required bool isProvisionalTaxTable,
  }) = _RefundSimulation;
}
