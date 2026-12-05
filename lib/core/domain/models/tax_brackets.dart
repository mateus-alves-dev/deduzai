import 'package:deduzai/core/domain/models/fiscal_year_tax_config.dart';

export 'package:deduzai/core/domain/models/fiscal_year_tax_config.dart'
    show TaxBracket;

/// Brazilian IRPF progressive tax brackets per fiscal year.
///
/// Thin facade over [FiscalYearTaxConfig] preserving backward compatibility
/// while gracefully falling back to the nearest configured fiscal year.
class TaxBrackets {
  const TaxBrackets._();

  /// Returns the progressive tax brackets for [year], falling back to the
  /// nearest configured fiscal year when [year] is not explicitly configured.
  static List<TaxBracket> forYear(int year) {
    return FiscalYearTaxConfig.resolve(year).config.brackets;
  }

  /// Computes the total income tax due (in centavos) for a given
  /// [taxableIncomeInCents] using the progressive table resolved for [year].
  ///
  /// Returns 0 when [taxableIncomeInCents] ≤ 0.
  static int computeTaxInCents(int taxableIncomeInCents, int year) {
    if (taxableIncomeInCents <= 0) return 0;

    final brackets = forYear(year);

    // Find the bracket that contains taxableIncomeInCents.
    var applicable = brackets.last;
    for (final bracket in brackets) {
      if (bracket.upperLimitInCents != null &&
          taxableIncomeInCents <= bracket.upperLimitInCents!) {
        applicable = bracket;
        break;
      }
    }

    final raw =
        (taxableIncomeInCents * applicable.ratePercent / 100).round() -
        applicable.deductionInCents;

    return raw < 0 ? 0 : raw;
  }
}
