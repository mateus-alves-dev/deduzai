import 'package:deduzai/core/domain/models/category.dart';
import 'package:deduzai/core/domain/models/deduction_caps.dart';
import 'package:deduzai/core/domain/models/tax_brackets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('TaxBrackets.computeTaxInCents (2024)', () {
    test('exempt at boundary — exactly at 0% upper limit', () {
      expect(TaxBrackets.computeTaxInCents(2696320, 2024), 0);
    });

    test('7.5% bracket', () {
      // (3000000 * 7.5 / 100) - 202224 = 225000 - 202224 = 22776
      expect(TaxBrackets.computeTaxInCents(3000000, 2024), 22776);
    });

    test('15% bracket', () {
      // (4000000 * 15 / 100) - 456623 = 600000 - 456623 = 143377
      expect(TaxBrackets.computeTaxInCents(4000000, 2024), 143377);
    });

    test('22.5% bracket', () {
      // (5000000 * 22.5 / 100) - 794317 = 1125000 - 794317 = 330683
      expect(TaxBrackets.computeTaxInCents(5000000, 2024), 330683);
    });

    test('27.5% bracket', () {
      // (10000000 * 27.5 / 100) - 1074098 = 2750000 - 1074098 = 1675902
      expect(TaxBrackets.computeTaxInCents(10000000, 2024), 1675902);
    });
  });

  group('TaxBrackets.computeTaxInCents (2025)', () {
    test('exempt bracket — income well below limit', () {
      expect(TaxBrackets.computeTaxInCents(2000000, 2025), 0);
    });

    test('exempt at boundary — exactly at 0% upper limit', () {
      expect(TaxBrackets.computeTaxInCents(2846720, 2025), 0);
    });

    test('7.5% bracket', () {
      // (3000000 * 7.5 / 100) - 213504 = 225000 - 213504 = 11496
      expect(TaxBrackets.computeTaxInCents(3000000, 2025), 11496);
    });

    test('15% bracket', () {
      // (4000000 * 15 / 100) - 467903 = 600000 - 467903 = 132097
      expect(TaxBrackets.computeTaxInCents(4000000, 2025), 132097);
    });

    test('22.5% bracket', () {
      // (5000000 * 22.5 / 100) - 805497 = 1125000 - 805497 = 319503
      expect(TaxBrackets.computeTaxInCents(5000000, 2025), 319503);
    });

    test('27.5% bracket', () {
      // (10000000 * 27.5 / 100) - 1085378 = 2750000 - 1085378 = 1664622
      expect(TaxBrackets.computeTaxInCents(10000000, 2025), 1664622);
    });

    test('zero income returns 0', () {
      expect(TaxBrackets.computeTaxInCents(0, 2025), 0);
    });

    test('negative income returns 0', () {
      expect(TaxBrackets.computeTaxInCents(-100, 2025), 0);
    });
  });

  group('TaxBrackets.computeTaxInCents — year comparison', () {
    test('2023, 2024, and 2025 tables differ near exempt boundaries', () {
      // At R$ 26.000,00: taxable in 2023, exempt in 2024 and 2025.
      const income2023Boundary = 2600000;
      expect(TaxBrackets.computeTaxInCents(income2023Boundary, 2023), 7526);
      expect(TaxBrackets.computeTaxInCents(income2023Boundary, 2024), 0);
      expect(TaxBrackets.computeTaxInCents(income2023Boundary, 2025), 0);

      // At R$ 28.000,00: taxable in 2024, exempt in 2025.
      const income2024Boundary = 2800000;
      // (2800000 * 7.5 / 100) - 202224 = 210000 - 202224 = 7776
      expect(TaxBrackets.computeTaxInCents(income2024Boundary, 2024), 7776);
      expect(TaxBrackets.computeTaxInCents(income2024Boundary, 2025), 0);
    });
  });

  group('TaxBrackets.forYear — graceful fallback', () {
    test('supported year returns 5 brackets', () {
      final brackets = TaxBrackets.forYear(2025);
      expect(brackets, hasLength(5));
    });

    test('past unconfigured year falls back to 2023 without throwing', () {
      expect(TaxBrackets.forYear(2020), same(TaxBrackets.forYear(2023)));
      expect(
        TaxBrackets.computeTaxInCents(2600000, 2020),
        TaxBrackets.computeTaxInCents(2600000, 2023),
      );
    });

    test('future unconfigured year falls back to 2026 without throwing', () {
      expect(TaxBrackets.forYear(2030), same(TaxBrackets.forYear(2026)));
      expect(
        TaxBrackets.computeTaxInCents(10000000, 2030),
        TaxBrackets.computeTaxInCents(10000000, 2026),
      );
    });
  });

  group('DeductionCaps facade', () {
    test('returns standardized education cap for configured and fallback years',
        () {
      expect(DeductionCaps.capFor(DeductionCategory.educacao, 2023), 356150);
      expect(DeductionCaps.capFor(DeductionCategory.educacao, 2024), 356150);
      expect(DeductionCaps.capFor(DeductionCategory.educacao, 2025), 356150);
      expect(DeductionCaps.capFor(DeductionCategory.educacao, 2026), 356150);
      expect(DeductionCaps.capFor(DeductionCategory.educacao, 2020), 356150);
      expect(DeductionCaps.capFor(DeductionCategory.educacao, 2030), 356150);
      expect(DeductionCaps.capFor(DeductionCategory.saude, 2025), isNull);
    });

    test('exposes simplified discount and PGBL parameters with fallback', () {
      expect(DeductionCaps.simplifiedDiscountCapFor(2025), 1675434);
      expect(DeductionCaps.simplifiedDiscountCapFor(2030), 1675434);
      expect(DeductionCaps.simplifiedDiscountRateFor(2025), 20.0);
      expect(DeductionCaps.simplifiedDiscountRateFor(2020), 20.0);
      expect(DeductionCaps.pgblRateFor(2025), 12.0);
      expect(DeductionCaps.pgblRateFor(2030), 12.0);
    });
  });
}
