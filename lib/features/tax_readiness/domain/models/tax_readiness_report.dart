import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/domain/models/category.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'tax_readiness_report.freezed.dart';

/// Reason why an expense was flagged for a missing receipt.
enum MissingReceiptReason {
  /// Expense has no receipt row in `Receipts` and no legacy `receiptPath`.
  noReceiptAttached,

  /// Expense references one or more receipt paths, but none exist on storage.
  fileMissingOnDisk,
}

/// Flagged expense lacking an accessible receipt.
@freezed
abstract class MissingReceiptIssue with _$MissingReceiptIssue {
  const factory MissingReceiptIssue({
    required Expense expense,
    required MissingReceiptReason reason,
  }) = _MissingReceiptIssue;
}

/// Flagged Saúde or Educação expense missing CNPJ and/or beneficiary name.
@freezed
abstract class MissingProviderInfoIssue with _$MissingProviderInfoIssue {
  const factory MissingProviderInfoIssue({
    required Expense expense,
    required bool missingCnpj,
    required bool missingBeneficiario,
  }) = _MissingProviderInfoIssue;
}

/// Active recurring expense template with unconfirmed due occurrences in the
/// audited fiscal year.
@freezed
abstract class PendingRecurringIssue with _$PendingRecurringIssue {
  const factory PendingRecurringIssue({
    required RecurringExpense template,
    required List<DateTime> dueDates,
  }) = _PendingRecurringIssue;

  const PendingRecurringIssue._();

  int get occurrenceCount => dueDates.length;
}

/// Group of two or more expenses sharing the same calendar day, exact amount in
/// centavos, and deduction category.
@freezed
abstract class DuplicateExpenseGroup with _$DuplicateExpenseGroup {
  const factory DuplicateExpenseGroup({
    required DateTime date,
    required int amountInCents,
    required DeductionCategory category,
    required List<Expense> expenses,
  }) = _DuplicateExpenseGroup;
}

/// Result of a pre-filing tax readiness compliance audit for a fiscal year.
@freezed
abstract class TaxReadinessReport with _$TaxReadinessReport {
  const factory TaxReadinessReport({
    required int fiscalYear,
    required int score,
    required int evaluatedExpenseCount,
    required bool isEmpty,
    @Default([]) List<MissingReceiptIssue> missingReceipts,
    @Default([]) List<MissingProviderInfoIssue> missingProviderInfo,
    @Default([]) List<PendingRecurringIssue> pendingRecurring,
    @Default([]) List<DuplicateExpenseGroup> duplicateGroups,
  }) = _TaxReadinessReport;

  const TaxReadinessReport._();

  int get totalIssues =>
      missingReceipts.length +
      missingProviderInfo.length +
      pendingRecurring.length +
      duplicateGroups.length;

  bool get isReady => !isEmpty && totalIssues == 0;

  bool get hasIssues => totalIssues > 0;
}
