import 'package:deduzai/core/domain/models/category.dart';
import 'package:deduzai/core/domain/models/fiscal_year_tax_config.dart';

/// Deduction ceilings and IRPF parameters per fiscal year.
///
/// Thin facade delegating to [FiscalYearTaxConfig.resolve] so unconfigured
/// past and future fiscal years consistently inherit parameters from the
/// nearest configured fiscal year.
class DeductionCaps {
  const DeductionCaps._();

  /// Returns a map of category -> cap in centavos for [year].
  /// Categories absent from the map (or with null value) are unlimited.
  static Map<DeductionCategory, int?> forYear(int year) {
    return FiscalYearTaxConfig.resolve(year).config.categoryCapsInCents;
  }

  /// Returns the cap in centavos for a specific [category] and [year],
  /// or null if there is no ceiling.
  static int? capFor(DeductionCategory category, int year) {
    return forYear(year)[category];
  }

  /// Returns the fixed deduction per dependent in centavos for [year].
  static int dependentDeductionFor(int year) {
    return FiscalYearTaxConfig.resolve(year).config.dependentDeductionInCents;
  }

  /// Returns the Desconto Simplificado annual ceiling in centavos for [year].
  static int simplifiedDiscountCapFor(int year) {
    return FiscalYearTaxConfig.resolve(
      year,
    ).config.simplifiedDiscountCapInCents;
  }

  /// Returns the Desconto Simplificado percentage rate for [year] (e.g. 20.0).
  static double simplifiedDiscountRateFor(int year) {
    return FiscalYearTaxConfig.resolve(
      year,
    ).config.simplifiedDiscountRatePercent;
  }

  /// Returns the PGBL maximum deduction percentage of gross income for [year]
  /// (e.g. 12.0).
  static double pgblRateFor(int year) {
    return FiscalYearTaxConfig.resolve(year).config.pgblMaxRatePercent;
  }
}
