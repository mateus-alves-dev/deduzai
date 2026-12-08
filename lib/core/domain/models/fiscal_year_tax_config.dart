import 'package:deduzai/core/domain/models/category.dart';
import 'package:flutter/foundation.dart';

/// A single bracket in the progressive tax table.
class TaxBracket {
  const TaxBracket({
    required this.upperLimitInCents,
    required this.ratePercent,
    required this.deductionInCents,
  });

  /// Upper limit of this bracket in centavos.
  /// Use `null` for the last (unlimited) bracket.
  final int? upperLimitInCents;

  /// Tax rate as a percentage (e.g. 7.5 for 7.5%).
  final double ratePercent;

  /// Deduction amount for this bracket in centavos.
  final int deductionInCents;
}

/// Resolution result for a fiscal-year tax parameter lookup.
class TaxConfigResolution {
  const TaxConfigResolution({
    required this.config,
    required this.requestedYear,
  });

  /// Resolved fiscal-year configuration.
  final FiscalYearTaxConfig config;

  /// Fiscal year originally requested by the caller.
  final int requestedYear;

  /// Effective fiscal year whose parameters are being applied.
  int get effectiveYear => config.year;

  /// Whether [requestedYear] fell back to a different configured fiscal year.
  bool get isFallback => requestedYear != effectiveYear;

  /// Whether the resolved fiscal year parameters are marked provisional.
  bool get isProvisional => config.isProvisional;
}

/// Unified per-fiscal-year Brazilian IRPF tax parameters.
///
/// All monetary values are in integer centavos. Percentages are expressed as
/// doubles (e.g. `20.0` for 20%, `12.0` for 12%).
///
/// Adding a new fiscal year requires only adding an entry to [_configsByYear].
class FiscalYearTaxConfig {
  const FiscalYearTaxConfig({
    required this.year,
    required this.brackets,
    required this.categoryCapsInCents,
    required this.dependentDeductionInCents,
    required this.simplifiedDiscountRatePercent,
    required this.simplifiedDiscountCapInCents,
    required this.pgblMaxRatePercent,
    this.isProvisional = false,
  });

  final int year;
  final List<TaxBracket> brackets;
  final Map<DeductionCategory, int?> categoryCapsInCents;
  final int dependentDeductionInCents;
  final double simplifiedDiscountRatePercent;
  final int simplifiedDiscountCapInCents;
  final double pgblMaxRatePercent;
  final bool isProvisional;

  static const int _standardEducationCapInCents = 356150; // R$ 3.561,50
  static const int _standardDependentDeductionInCents = 227508; // R$ 2.275,08
  static const double _standardSimplifiedRatePercent = 20;
  static const int _standardSimplifiedCapInCents = 1675434; // R$ 16.754,34
  static const double _standardPgblMaxRatePercent = 12;

  static const List<TaxBracket> _brackets2023 = [
    TaxBracket(
      upperLimitInCents: 2499648,
      ratePercent: 0,
      deductionInCents: 0,
    ),
    TaxBracket(
      upperLimitInCents: 3326112,
      ratePercent: 7.5,
      deductionInCents: 187474,
    ),
    TaxBracket(
      upperLimitInCents: 4415880,
      ratePercent: 15,
      deductionInCents: 436580,
    ),
    TaxBracket(
      upperLimitInCents: 5499360,
      ratePercent: 22.5,
      deductionInCents: 768033,
    ),
    TaxBracket(
      upperLimitInCents: null,
      ratePercent: 27.5,
      deductionInCents: 1043450,
    ),
  ];

  static const List<TaxBracket> _brackets2024 = [
    TaxBracket(
      upperLimitInCents: 2696320,
      ratePercent: 0,
      deductionInCents: 0,
    ),
    TaxBracket(
      upperLimitInCents: 3391980,
      ratePercent: 7.5,
      deductionInCents: 202224,
    ),
    TaxBracket(
      upperLimitInCents: 4501260,
      ratePercent: 15,
      deductionInCents: 456623,
    ),
    TaxBracket(
      upperLimitInCents: 5597616,
      ratePercent: 22.5,
      deductionInCents: 794317,
    ),
    TaxBracket(
      upperLimitInCents: null,
      ratePercent: 27.5,
      deductionInCents: 1074098,
    ),
  ];

  /// Official Receita Federal annual progressive table for ano-calendário 2025
  /// (DIRPF 2026, consolidating Jan–Apr 2025 and May–Dec 2025 under
  /// Lei 15.191/2025).
  static const List<TaxBracket> _brackets2025 = [
    TaxBracket(
      upperLimitInCents: 2846720,
      ratePercent: 0,
      deductionInCents: 0,
    ),
    TaxBracket(
      upperLimitInCents: 3391980,
      ratePercent: 7.5,
      deductionInCents: 213504,
    ),
    TaxBracket(
      upperLimitInCents: 4501260,
      ratePercent: 15,
      deductionInCents: 467903,
    ),
    TaxBracket(
      upperLimitInCents: 5597616,
      ratePercent: 22.5,
      deductionInCents: 805497,
    ),
    TaxBracket(
      upperLimitInCents: null,
      ratePercent: 27.5,
      deductionInCents: 1085378,
    ),
  ];

  static const Map<int, FiscalYearTaxConfig> _configsByYear = {
    2023: FiscalYearTaxConfig(
      year: 2023,
      brackets: _brackets2023,
      categoryCapsInCents: {
        DeductionCategory.educacao: _standardEducationCapInCents,
      },
      dependentDeductionInCents: _standardDependentDeductionInCents,
      simplifiedDiscountRatePercent: _standardSimplifiedRatePercent,
      simplifiedDiscountCapInCents: _standardSimplifiedCapInCents,
      pgblMaxRatePercent: _standardPgblMaxRatePercent,
    ),
    2024: FiscalYearTaxConfig(
      year: 2024,
      brackets: _brackets2024,
      categoryCapsInCents: {
        DeductionCategory.educacao: _standardEducationCapInCents,
      },
      dependentDeductionInCents: _standardDependentDeductionInCents,
      simplifiedDiscountRatePercent: _standardSimplifiedRatePercent,
      simplifiedDiscountCapInCents: _standardSimplifiedCapInCents,
      pgblMaxRatePercent: _standardPgblMaxRatePercent,
    ),
    2025: FiscalYearTaxConfig(
      year: 2025,
      brackets: _brackets2025,
      categoryCapsInCents: {
        DeductionCategory.educacao: _standardEducationCapInCents,
      },
      dependentDeductionInCents: _standardDependentDeductionInCents,
      simplifiedDiscountRatePercent: _standardSimplifiedRatePercent,
      simplifiedDiscountCapInCents: _standardSimplifiedCapInCents,
      pgblMaxRatePercent: _standardPgblMaxRatePercent,
    ),
    2026: FiscalYearTaxConfig(
      year: 2026,
      brackets: _brackets2025,
      categoryCapsInCents: {
        DeductionCategory.educacao: _standardEducationCapInCents,
      },
      dependentDeductionInCents: _standardDependentDeductionInCents,
      simplifiedDiscountRatePercent: _standardSimplifiedRatePercent,
      simplifiedDiscountCapInCents: _standardSimplifiedCapInCents,
      pgblMaxRatePercent: _standardPgblMaxRatePercent,
      isProvisional: true,
    ),
  };

  static Map<int, FiscalYearTaxConfig> _cloudOverrides =
      <int, FiscalYearTaxConfig>{};

  /// Replaces runtime cloud fiscal-year overrides fetched from
  /// `config/fiscalYears/{year}`.
  static void setCloudOverrides(Map<int, FiscalYearTaxConfig> overrides) {
    _cloudOverrides = Map<int, FiscalYearTaxConfig>.from(overrides);
  }

  /// Inserts or updates a runtime cloud override for `config.year`.
  static void upsertCloudOverride(FiscalYearTaxConfig config) {
    _cloudOverrides = {
      ..._cloudOverrides,
      config.year: config,
    };
  }

  /// Clears all runtime cloud overrides, reverting strictly to bundled configs.
  static void clearCloudOverrides() {
    _cloudOverrides = <int, FiscalYearTaxConfig>{};
  }

  /// Sorted list of configured fiscal years.
  static List<int> get supportedYears =>
      ({..._configsByYear.keys, ..._cloudOverrides.keys}.toList()..sort());

  /// Returns the exact configuration for [year], or `null` if unconfigured.
  static FiscalYearTaxConfig? forExactYear(int year) =>
      _cloudOverrides[year] ?? _configsByYear[year];

  /// Resolves tax configuration for [year], falling back gracefully to the
  /// nearest configured fiscal year when [year] is not explicitly configured:
  /// - Exact year match -> exact configuration.
  /// - Future year (`year > latest`) -> latest configured year.
  /// - Past year (`year < earliest`) -> earliest configured year.
  /// - Gap between configured years -> nearest earlier configured year.
  static TaxConfigResolution resolve(int year) =>
      resolveFrom(year, {..._configsByYear, ..._cloudOverrides});

  @visibleForTesting
  static TaxConfigResolution resolveFrom(
    int year,
    Map<int, FiscalYearTaxConfig> registry,
  ) {
    final exact = registry[year];
    if (exact != null) {
      return TaxConfigResolution(config: exact, requestedYear: year);
    }

    final sortedYears = registry.keys.toList()..sort();
    final int fallbackYear;
    if (year > sortedYears.last) {
      fallbackYear = sortedYears.last;
    } else if (year < sortedYears.first) {
      fallbackYear = sortedYears.first;
    } else {
      fallbackYear = sortedYears.lastWhere((y) => y < year);
    }

    return TaxConfigResolution(
      config: registry[fallbackYear]!,
      requestedYear: year,
    );
  }
}
