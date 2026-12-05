import 'package:deduzai/core/domain/models/fiscal_year_tax_config.dart';
import 'package:deduzai/core/domain/models/refund_simulation.dart';
import 'package:deduzai/core/domain/models/tax_brackets.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'refund_simulation_service.g.dart';

@riverpod
RefundSimulationService refundSimulationService(Ref ref) =>
    const RefundSimulationService();

/// Computes side-by-side Brazilian IRPF tax estimates comparing
/// Modelo Completo and Desconto Simplificado.
class RefundSimulationService {
  const RefundSimulationService();

  /// Simulates both Modelo Completo and Desconto Simplificado for a given
  /// [grossIncomeInCents], [totalDeductibleInCents], and [fiscalYear].
  ///
  /// The estimation assumes tax is computed on declared taxable gross annual
  /// income. Savings for each regime equal tax without deductions minus tax
  /// owed under that regime.
  RefundSimulation simulate({
    required int grossIncomeInCents,
    required int totalDeductibleInCents,
    required int fiscalYear,
  }) {
    final resolution = FiscalYearTaxConfig.resolve(fiscalYear);
    final config = resolution.config;
    final effectiveYear = resolution.effectiveYear;

    final safeGross = grossIncomeInCents < 0 ? 0 : grossIncomeInCents;
    final safeDeductible =
        totalDeductibleInCents < 0 ? 0 : totalDeductibleInCents;

    // Modelo Completo
    final taxableBase = (safeGross - safeDeductible).clamp(0, safeGross);
    final taxWithout = TaxBrackets.computeTaxInCents(safeGross, effectiveYear);
    final taxWith = TaxBrackets.computeTaxInCents(taxableBase, effectiveYear);
    final refund = taxWithout - taxWith;
    final effectiveRate = safeGross > 0 ? (taxWith / safeGross) * 100 : 0.0;

    // Desconto Simplificado (replaces itemized & dependent deductions)
    final rawSimplifiedDiscount =
        (safeGross * config.simplifiedDiscountRatePercent / 100).round();
    final simplifiedDiscount = rawSimplifiedDiscount.clamp(
      0,
      config.simplifiedDiscountCapInCents,
    );
    final simplifiedTaxableBase =
        (safeGross - simplifiedDiscount).clamp(0, safeGross);
    final simplifiedTax = TaxBrackets.computeTaxInCents(
      simplifiedTaxableBase,
      effectiveYear,
    );
    final simplifiedRefund = taxWithout - simplifiedTax;
    final simplifiedEffectiveRate =
        safeGross > 0 ? (simplifiedTax / safeGross) * 100 : 0.0;

    final TaxRegime recommendedRegime;
    if (taxWith < simplifiedTax) {
      recommendedRegime = TaxRegime.complete;
    } else if (simplifiedTax < taxWith) {
      recommendedRegime = TaxRegime.simplified;
    } else {
      recommendedRegime = TaxRegime.tie;
    }
    final savingsDelta = (simplifiedTax - taxWith).abs();

    return RefundSimulation(
      grossIncomeInCents: grossIncomeInCents,
      totalDeductibleInCents: totalDeductibleInCents,
      taxableBaseInCents: taxableBase,
      taxWithoutDeductionsInCents: taxWithout,
      taxWithDeductionsInCents: taxWith,
      estimatedRefundInCents: refund,
      effectiveRatePercent: _roundRate(effectiveRate),
      simplifiedDiscountInCents: simplifiedDiscount,
      simplifiedDiscountCapInCents: config.simplifiedDiscountCapInCents,
      simplifiedTaxableBaseInCents: simplifiedTaxableBase,
      simplifiedTaxInCents: simplifiedTax,
      simplifiedEstimatedRefundInCents: simplifiedRefund,
      simplifiedEffectiveRatePercent: _roundRate(simplifiedEffectiveRate),
      recommendedRegime: recommendedRegime,
      savingsDeltaInCents: savingsDelta,
      requestedFiscalYear: resolution.requestedYear,
      effectiveFiscalYear: resolution.effectiveYear,
      isFallbackTaxTable: resolution.isFallback,
      isProvisionalTaxTable: resolution.isProvisional,
    );
  }

  double _roundRate(double rate) => double.parse(rate.toStringAsFixed(2));
}
