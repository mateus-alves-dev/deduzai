// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'expense_review.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_ExpenseReview _$ExpenseReviewFromJson(Map<String, dynamic> json) =>
    _ExpenseReview(
      expenseId: json['expenseId'] as String,
      accountantId: json['accountantId'] as String,
      status: $enumDecode(
        _$ExpenseReviewStatusEnumMap,
        json['status'],
        unknownValue: ExpenseReviewStatus.pending,
      ),
      reviewedAt: DateTime.parse(json['reviewedAt'] as String),
      note: json['note'] as String?,
      suggestedCategory: $enumDecodeNullable(
        _$DeductionCategoryEnumMap,
        json['suggestedCategory'],
        unknownValue: JsonKey.nullForUndefinedEnumValue,
      ),
      expenseUpdatedAtAtReview: json['expenseUpdatedAtAtReview'] == null
          ? null
          : DateTime.parse(json['expenseUpdatedAtAtReview'] as String),
      localResubmitted: json['localResubmitted'] as bool? ?? false,
    );

Map<String, dynamic> _$ExpenseReviewToJson(
  _ExpenseReview instance,
) => <String, dynamic>{
  'expenseId': instance.expenseId,
  'accountantId': instance.accountantId,
  'status': _$ExpenseReviewStatusEnumMap[instance.status]!,
  'reviewedAt': instance.reviewedAt.toIso8601String(),
  'note': instance.note,
  'suggestedCategory': _$DeductionCategoryEnumMap[instance.suggestedCategory],
  'expenseUpdatedAtAtReview': instance.expenseUpdatedAtAtReview
      ?.toIso8601String(),
  'localResubmitted': instance.localResubmitted,
};

const _$ExpenseReviewStatusEnumMap = {
  ExpenseReviewStatus.pending: 'pending',
  ExpenseReviewStatus.approved: 'approved',
  ExpenseReviewStatus.needsFix: 'needs_fix',
};

const _$DeductionCategoryEnumMap = {
  DeductionCategory.saude: 'saude',
  DeductionCategory.educacao: 'educacao',
  DeductionCategory.pensaoAlimenticia: 'pensaoAlimenticia',
  DeductionCategory.previdenciaPrivada: 'previdenciaPrivada',
  DeductionCategory.dependentes: 'dependentes',
  DeductionCategory.previdenciaSocial: 'previdenciaSocial',
  DeductionCategory.doacoesIncentivadas: 'doacoesIncentivadas',
  DeductionCategory.livroCaixa: 'livroCaixa',
};
