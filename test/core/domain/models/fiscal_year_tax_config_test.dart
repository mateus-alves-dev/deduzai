import 'package:deduzai/core/domain/models/category.dart';
import 'package:deduzai/core/domain/models/fiscal_year_tax_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('FiscalYearTaxConfig.forExactYear', () {
    test('returns explicit entries for 2023, 2024, 2025, and 2026', () {
      for (final year in [2023, 2024, 2025, 2026]) {
        final config = FiscalYearTaxConfig.forExactYear(year);
        expect(config, isNotNull, reason: 'Expected config for $year');
        expect(config!.year, year);
        expect(config.brackets, hasLength(5));
        expect(config.categoryCapsInCents[DeductionCategory.educacao], 356150);
        expect(config.dependentDeductionInCents, 227508);
        expect(config.simplifiedDiscountRatePercent, 20.0);
        expect(config.simplifiedDiscountCapInCents, 1675434);
        expect(config.pgblMaxRatePercent, 12.0);
      }
    });

    test('returns null for unconfigured years', () {
      expect(FiscalYearTaxConfig.forExactYear(2020), isNull);
      expect(FiscalYearTaxConfig.forExactYear(2021), isNull);
      expect(FiscalYearTaxConfig.forExactYear(2027), isNull);
      expect(FiscalYearTaxConfig.forExactYear(2030), isNull);
    });

    test('marks 2026 as provisional and 2023–2025 as finalized', () {
      expect(FiscalYearTaxConfig.forExactYear(2023)!.isProvisional, isFalse);
      expect(FiscalYearTaxConfig.forExactYear(2024)!.isProvisional, isFalse);
      expect(FiscalYearTaxConfig.forExactYear(2025)!.isProvisional, isFalse);
      expect(FiscalYearTaxConfig.forExactYear(2026)!.isProvisional, isTrue);
    });

    test('2025 brackets match official DIRPF 2026 annual table', () {
      final brackets = FiscalYearTaxConfig.forExactYear(2025)!.brackets;
      expect(brackets[0].upperLimitInCents, 2846720);
      expect(brackets[0].ratePercent, 0);
      expect(brackets[0].deductionInCents, 0);

      expect(brackets[1].upperLimitInCents, 3391980);
      expect(brackets[1].ratePercent, 7.5);
      expect(brackets[1].deductionInCents, 213504);

      expect(brackets[2].upperLimitInCents, 4501260);
      expect(brackets[2].ratePercent, 15);
      expect(brackets[2].deductionInCents, 467903);

      expect(brackets[3].upperLimitInCents, 5597616);
      expect(brackets[3].ratePercent, 22.5);
      expect(brackets[3].deductionInCents, 805497);

      expect(brackets[4].upperLimitInCents, isNull);
      expect(brackets[4].ratePercent, 27.5);
      expect(brackets[4].deductionInCents, 1085378);
    });
  });

  group('FiscalYearTaxConfig.resolve', () {
    test('exact year match is not fallback', () {
      final resolution = FiscalYearTaxConfig.resolve(2025);
      expect(resolution.requestedYear, 2025);
      expect(resolution.effectiveYear, 2025);
      expect(resolution.isFallback, isFalse);
      expect(resolution.isProvisional, isFalse);
    });

    test('2026 exact match is provisional and not fallback', () {
      final resolution = FiscalYearTaxConfig.resolve(2026);
      expect(resolution.requestedYear, 2026);
      expect(resolution.effectiveYear, 2026);
      expect(resolution.isFallback, isFalse);
      expect(resolution.isProvisional, isTrue);
    });

    test('future unconfigured year falls back to latest configured year', () {
      final resolution = FiscalYearTaxConfig.resolve(2028);
      expect(resolution.requestedYear, 2028);
      expect(resolution.effectiveYear, 2026);
      expect(resolution.isFallback, isTrue);
      expect(resolution.isProvisional, isTrue);
      expect(
        resolution.config.categoryCapsInCents[DeductionCategory.educacao],
        356150,
      );
      expect(resolution.config.simplifiedDiscountCapInCents, 1675434);
      expect(resolution.config.pgblMaxRatePercent, 12.0);
    });

    test('past unconfigured year falls back to earliest configured year', () {
      final resolution = FiscalYearTaxConfig.resolve(2021);
      expect(resolution.requestedYear, 2021);
      expect(resolution.effectiveYear, 2023);
      expect(resolution.isFallback, isTrue);
      expect(resolution.isProvisional, isFalse);
      expect(
        resolution.config.categoryCapsInCents[DeductionCategory.educacao],
        356150,
      );
    });

    test('gap between configured years falls back to nearest earlier year', () {
      final config2023 = FiscalYearTaxConfig.forExactYear(2023)!;
      final config2026 = FiscalYearTaxConfig.forExactYear(2026)!;
      final sparseRegistry = {2023: config2023, 2026: config2026};

      final resolution = FiscalYearTaxConfig.resolveFrom(2025, sparseRegistry);
      expect(resolution.requestedYear, 2025);
      expect(resolution.effectiveYear, 2023);
      expect(resolution.isFallback, isTrue);
      expect(resolution.config, same(config2023));
    });
  });
}
