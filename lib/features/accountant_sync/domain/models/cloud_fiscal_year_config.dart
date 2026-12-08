import 'package:deduzai/core/domain/models/category.dart';
import 'package:deduzai/core/domain/models/fiscal_year_tax_config.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'cloud_fiscal_year_config.freezed.dart';
part 'cloud_fiscal_year_config.g.dart';

/// Single progressive IRPF tax bracket parsed from `config/fiscalYears/{year}`.
@freezed
abstract class CloudTaxBracket with _$CloudTaxBracket {
  const factory CloudTaxBracket({
    required double ratePercent,
    required int deductionInCents,
    int? upperLimitInCents,
  }) = _CloudTaxBracket;

  const CloudTaxBracket._();

  factory CloudTaxBracket.fromJson(Map<String, dynamic> json) =>
      _$CloudTaxBracketFromJson(json);

  TaxBracket toTaxBracket() => TaxBracket(
        upperLimitInCents: upperLimitInCents,
        ratePercent: ratePercent,
        deductionInCents: deductionInCents,
      );
}

/// Remote fiscal-year tax parameters stored in Firestore
/// `config/fiscalYears/{year}`.
@freezed
abstract class CloudFiscalYearConfig with _$CloudFiscalYearConfig {
  // Freezed forwards @JsonSerializable from factory constructors to the
  // generated concrete class.
  // ignore: invalid_annotation_target
  @JsonSerializable(explicitToJson: true)
  const factory CloudFiscalYearConfig({
    required int year,
    required int educationCapInCents,
    required double pgblRatePercent,
    required int dependentDeductionInCents,
    required List<CloudTaxBracket> brackets,
    @Default(20) double simplifiedDiscountRatePercent,
    @Default(1675434) int simplifiedDiscountCapInCents,
    @Default(false) bool isProvisional,
    DateTime? updatedAt,
  }) = _CloudFiscalYearConfig;

  const CloudFiscalYearConfig._();

  factory CloudFiscalYearConfig.fromJson(Map<String, dynamic> json) =>
      _$CloudFiscalYearConfigFromJson(json);

  FiscalYearTaxConfig toFiscalYearTaxConfig() => FiscalYearTaxConfig(
        year: year,
        brackets: brackets.map((b) => b.toTaxBracket()).toList(),
        categoryCapsInCents: {
          DeductionCategory.educacao: educationCapInCents,
        },
        dependentDeductionInCents: dependentDeductionInCents,
        simplifiedDiscountRatePercent: simplifiedDiscountRatePercent,
        simplifiedDiscountCapInCents: simplifiedDiscountCapInCents,
        pgblMaxRatePercent: pgblRatePercent,
        isProvisional: isProvisional,
      );
}
