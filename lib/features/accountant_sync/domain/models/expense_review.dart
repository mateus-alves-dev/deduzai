import 'package:deduzai/core/domain/models/category.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'expense_review.freezed.dart';
part 'expense_review.g.dart';

/// Accountant review status stored in `users/{clientUid}/reviews/{expenseId}`.
enum ExpenseReviewStatus {
  @JsonValue('pending')
  pending('pending', 'Aguardando revisão'),
  @JsonValue('approved')
  approved('approved', 'Aprovado'),
  @JsonValue('needs_fix')
  needsFix('needs_fix', 'Precisa de ajuste');

  const ExpenseReviewStatus(this.value, this.label);

  final String value;
  final String label;

  static ExpenseReviewStatus? tryParse(String? raw) {
    if (raw == null) return null;
    for (final status in values) {
      if (status.value == raw) return status;
    }
    return null;
  }

  static ExpenseReviewStatus fromValue(String? raw) =>
      tryParse(raw) ?? ExpenseReviewStatus.pending;
}

/// Domain model for an accountant review attached to a taxpayer expense.
@freezed
abstract class ExpenseReview with _$ExpenseReview {
  const factory ExpenseReview({
    required String expenseId,
    required String accountantId,
    // Freezed forwards @JsonKey from factory parameters to the generated field.
    // ignore: invalid_annotation_target
    @JsonKey(unknownEnumValue: ExpenseReviewStatus.pending)
    required ExpenseReviewStatus status,
    required DateTime reviewedAt,
    String? note,
    // Freezed forwards @JsonKey from factory parameters to the generated field.
    // ignore: invalid_annotation_target
    @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)
    DeductionCategory? suggestedCategory,
    DateTime? expenseUpdatedAtAtReview,
    @Default(false) bool localResubmitted,
  }) = _ExpenseReview;

  const ExpenseReview._();

  factory ExpenseReview.fromJson(Map<String, dynamic> json) =>
      _$ExpenseReviewFromJson(json);

  bool get isResubmitted =>
      status == ExpenseReviewStatus.needsFix && localResubmitted;

  bool get needsFix =>
      status == ExpenseReviewStatus.needsFix && !localResubmitted;

  bool get isApproved => status == ExpenseReviewStatus.approved;

  String get displayLabel =>
      isResubmitted ? 'Reenviado para revisão' : status.label;
}
