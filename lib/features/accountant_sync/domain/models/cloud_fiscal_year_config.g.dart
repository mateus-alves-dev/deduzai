// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'cloud_fiscal_year_config.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_CloudTaxBracket _$CloudTaxBracketFromJson(Map<String, dynamic> json) =>
    _CloudTaxBracket(
      ratePercent: (json['ratePercent'] as num).toDouble(),
      deductionInCents: (json['deductionInCents'] as num).toInt(),
      upperLimitInCents: (json['upperLimitInCents'] as num?)?.toInt(),
    );

Map<String, dynamic> _$CloudTaxBracketToJson(_CloudTaxBracket instance) =>
    <String, dynamic>{
      'ratePercent': instance.ratePercent,
      'deductionInCents': instance.deductionInCents,
      'upperLimitInCents': instance.upperLimitInCents,
    };

_CloudFiscalYearConfig _$CloudFiscalYearConfigFromJson(
  Map<String, dynamic> json,
) => _CloudFiscalYearConfig(
  year: (json['year'] as num).toInt(),
  educationCapInCents: (json['educationCapInCents'] as num).toInt(),
  pgblRatePercent: (json['pgblRatePercent'] as num).toDouble(),
  dependentDeductionInCents: (json['dependentDeductionInCents'] as num).toInt(),
  brackets: (json['brackets'] as List<dynamic>)
      .map((e) => CloudTaxBracket.fromJson(e as Map<String, dynamic>))
      .toList(),
  simplifiedDiscountRatePercent:
      (json['simplifiedDiscountRatePercent'] as num?)?.toDouble() ?? 20,
  simplifiedDiscountCapInCents:
      (json['simplifiedDiscountCapInCents'] as num?)?.toInt() ?? 1675434,
  isProvisional: json['isProvisional'] as bool? ?? false,
  updatedAt: json['updatedAt'] == null
      ? null
      : DateTime.parse(json['updatedAt'] as String),
);

Map<String, dynamic> _$CloudFiscalYearConfigToJson(
  _CloudFiscalYearConfig instance,
) => <String, dynamic>{
  'year': instance.year,
  'educationCapInCents': instance.educationCapInCents,
  'pgblRatePercent': instance.pgblRatePercent,
  'dependentDeductionInCents': instance.dependentDeductionInCents,
  'brackets': instance.brackets.map((e) => e.toJson()).toList(),
  'simplifiedDiscountRatePercent': instance.simplifiedDiscountRatePercent,
  'simplifiedDiscountCapInCents': instance.simplifiedDiscountCapInCents,
  'isProvisional': instance.isProvisional,
  'updatedAt': instance.updatedAt?.toIso8601String(),
};
