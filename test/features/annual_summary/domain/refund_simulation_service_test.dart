import 'package:deduzai/core/domain/models/refund_simulation.dart';
import 'package:deduzai/features/annual_summary/domain/refund_simulation_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const service = RefundSimulationService();
  const year = 2025;

  group('RefundSimulationService.simulate — Modelo Completo & Simplificado',
      () {
    test(
      r'complete wins — high income with R$ 20.000 deductions above cap',
      () {
      final result = service.simulate(
        grossIncomeInCents: 10000000,
        totalDeductibleInCents: 2000000,
        fiscalYear: year,
      );

      // Modelo Completo (2025 official DIRPF 2026 brackets)
      expect(result.taxableBaseInCents, 8000000);
      expect(result.taxWithoutDeductionsInCents, 1664622);
      expect(result.taxWithDeductionsInCents, 1114622);
      expect(result.estimatedRefundInCents, 550000);
      expect(result.effectiveRatePercent, 11.15);

      // Desconto Simplificado (20% of R$ 100k = R$ 20k -> capped at 1675434)
      expect(result.simplifiedDiscountInCents, 1675434);
      expect(result.simplifiedDiscountCapInCents, 1675434);
      expect(result.simplifiedTaxableBaseInCents, 8324566);
      expect(result.simplifiedTaxInCents, 1203878);
      expect(result.simplifiedEstimatedRefundInCents, 460744);
      expect(result.simplifiedEffectiveRatePercent, 12.04);

      // Recommendation & delta
      expect(result.recommendedRegime, TaxRegime.complete);
      expect(result.savingsDeltaInCents, 1203878 - 1114622);
      expect(result.savingsDeltaInCents, 89256);

      // Metadata
      expect(result.requestedFiscalYear, 2025);
      expect(result.effectiveFiscalYear, 2025);
      expect(result.isFallbackTaxTable, isFalse);
      expect(result.isProvisionalTaxTable, isFalse);
    });

    test(r'simplified wins — gross below cap threshold (R$ 50.000)', () {
      // 20% of R$ 50.000 = R$ 10.000 (< R$ 16.754,34 cap)
      final result = service.simulate(
        grossIncomeInCents: 5000000,
        totalDeductibleInCents: 500000,
        fiscalYear: year,
      );

      expect(result.simplifiedDiscountInCents, 1000000);
      expect(result.simplifiedTaxableBaseInCents, 4000000);
      expect(result.simplifiedTaxInCents, 132097);

      // Complete taxable base = 4.500.000 -> 15% * 4500000 - 467903 = 207097
      expect(result.taxableBaseInCents, 4500000);
      expect(result.taxWithDeductionsInCents, 207097);

      expect(result.recommendedRegime, TaxRegime.simplified);
      expect(result.savingsDeltaInCents, 207097 - 132097);
      expect(result.savingsDeltaInCents, 75000);
    });

    test('simplified wins — high income with low itemized deductions', () {
      final result = service.simulate(
        grossIncomeInCents: 10000000,
        totalDeductibleInCents: 500000,
        fiscalYear: year,
      );

      expect(result.simplifiedDiscountInCents, 1675434);
      expect(result.simplifiedTaxableBaseInCents, 8324566);
      expect(result.recommendedRegime, TaxRegime.simplified);
      expect(
        result.savingsDeltaInCents,
        result.taxWithDeductionsInCents - result.simplifiedTaxInCents,
      );
      expect(result.savingsDeltaInCents, greaterThan(0));
    });

    test('simplified ignores itemized deductions and dependents', () {
      final lowDeductions = service.simulate(
        grossIncomeInCents: 10000000,
        totalDeductibleInCents: 100000,
        fiscalYear: year,
      );
      final highDeductions = service.simulate(
        grossIncomeInCents: 10000000,
        totalDeductibleInCents: 2955016,
        fiscalYear: year,
      );

      expect(
        highDeductions.simplifiedDiscountInCents,
        lowDeductions.simplifiedDiscountInCents,
      );
      expect(
        highDeductions.simplifiedTaxableBaseInCents,
        lowDeductions.simplifiedTaxableBaseInCents,
      );
      expect(
        highDeductions.simplifiedTaxInCents,
        lowDeductions.simplifiedTaxInCents,
      );
    });

    test('tie — deductions exactly match simplified discount', () {
      final result = service.simulate(
        grossIncomeInCents: 10000000,
        totalDeductibleInCents: 1675434,
        fiscalYear: year,
      );

      expect(result.taxWithDeductionsInCents, result.simplifiedTaxInCents);
      expect(result.recommendedRegime, TaxRegime.tie);
      expect(result.savingsDeltaInCents, 0);
    });

    test('zero income — all values are zero and regimes tie', () {
      final result = service.simulate(
        grossIncomeInCents: 0,
        totalDeductibleInCents: 500000,
        fiscalYear: year,
      );

      expect(result.taxableBaseInCents, 0);
      expect(result.taxWithoutDeductionsInCents, 0);
      expect(result.taxWithDeductionsInCents, 0);
      expect(result.estimatedRefundInCents, 0);
      expect(result.effectiveRatePercent, 0.0);

      expect(result.simplifiedDiscountInCents, 0);
      expect(result.simplifiedTaxableBaseInCents, 0);
      expect(result.simplifiedTaxInCents, 0);
      expect(result.simplifiedEstimatedRefundInCents, 0);
      expect(result.simplifiedEffectiveRatePercent, 0.0);

      expect(result.recommendedRegime, TaxRegime.tie);
      expect(result.savingsDeltaInCents, 0);
    });

    test('zero deductions — simplified wins on taxable income', () {
      final result = service.simulate(
        grossIncomeInCents: 5000000,
        totalDeductibleInCents: 0,
        fiscalYear: year,
      );

      expect(result.taxableBaseInCents, 5000000);
      expect(result.estimatedRefundInCents, 0);
      expect(
        result.taxWithDeductionsInCents,
        result.taxWithoutDeductionsInCents,
      );
      expect(result.recommendedRegime, TaxRegime.simplified);
      expect(
        result.savingsDeltaInCents,
        result.taxWithoutDeductionsInCents - result.simplifiedTaxInCents,
      );
    });

    test('deductions exceed income — taxable base clamped to 0', () {
      final result = service.simulate(
        grossIncomeInCents: 1000000,
        totalDeductibleInCents: 2000000,
        fiscalYear: year,
      );

      expect(result.taxableBaseInCents, 0);
      expect(result.taxWithoutDeductionsInCents, 0);
      expect(result.taxWithDeductionsInCents, 0);
      expect(result.estimatedRefundInCents, 0);
      expect(result.simplifiedTaxInCents, 0);
      expect(result.recommendedRegime, TaxRegime.tie);
      expect(result.savingsDeltaInCents, 0);
    });

    test('exempt income — no tax and tie between models', () {
      final result = service.simulate(
        grossIncomeInCents: 2000000,
        totalDeductibleInCents: 500000,
        fiscalYear: year,
      );

      expect(result.taxableBaseInCents, 1500000);
      expect(result.taxWithoutDeductionsInCents, 0);
      expect(result.taxWithDeductionsInCents, 0);
      expect(result.estimatedRefundInCents, 0);
      expect(result.simplifiedTaxInCents, 0);
      expect(result.recommendedRegime, TaxRegime.tie);
      expect(result.savingsDeltaInCents, 0);
    });

    test('effective rates match formulas for both regimes', () {
      final result = service.simulate(
        grossIncomeInCents: 10000000,
        totalDeductibleInCents: 2000000,
        fiscalYear: year,
      );

      final expectedComplete = double.parse(
        (result.taxWithDeductionsInCents / result.grossIncomeInCents * 100)
            .toStringAsFixed(2),
      );
      final expectedSimplified = double.parse(
        (result.simplifiedTaxInCents / result.grossIncomeInCents * 100)
            .toStringAsFixed(2),
      );
      expect(result.effectiveRatePercent, expectedComplete);
      expect(result.simplifiedEffectiveRatePercent, expectedSimplified);
    });

    test('provisional fiscal year 2026 flags isProvisionalTaxTable', () {
      final result = service.simulate(
        grossIncomeInCents: 10000000,
        totalDeductibleInCents: 2000000,
        fiscalYear: 2026,
      );

      expect(result.requestedFiscalYear, 2026);
      expect(result.effectiveFiscalYear, 2026);
      expect(result.isFallbackTaxTable, isFalse);
      expect(result.isProvisionalTaxTable, isTrue);
    });

    test(
      'future unconfigured fiscal year falls back to 2026 without error',
      () {
      final result = service.simulate(
        grossIncomeInCents: 10000000,
        totalDeductibleInCents: 2000000,
        fiscalYear: 2028,
      );

      expect(result.requestedFiscalYear, 2028);
      expect(result.effectiveFiscalYear, 2026);
      expect(result.isFallbackTaxTable, isTrue);
      expect(result.isProvisionalTaxTable, isTrue);
      expect(result.recommendedRegime, TaxRegime.complete);
    });

    test('past unconfigured fiscal year falls back to 2023 without error', () {
      final result = service.simulate(
        grossIncomeInCents: 10000000,
        totalDeductibleInCents: 2000000,
        fiscalYear: 2021,
      );

      expect(result.requestedFiscalYear, 2021);
      expect(result.effectiveFiscalYear, 2023);
      expect(result.isFallbackTaxTable, isTrue);
      expect(result.isProvisionalTaxTable, isFalse);
      expect(result.recommendedRegime, TaxRegime.complete);
    });
  });
}
