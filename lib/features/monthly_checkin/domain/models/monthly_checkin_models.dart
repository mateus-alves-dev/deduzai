import 'package:deduzai/features/tax_readiness/domain/models/tax_readiness_report.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'monthly_checkin_models.freezed.dart';

/// Persisted user intent recorded in `monthly_checkins.outcome`.
enum MonthlyCheckinOutcome {
  completed('completed'),
  noExpenses('no_expenses');

  const MonthlyCheckinOutcome(this.value);

  final String value;

  static MonthlyCheckinOutcome? tryParse(String? raw) {
    if (raw == null) return null;
    for (final outcome in values) {
      if (outcome.value == raw) return outcome;
    }
    return null;
  }
}

/// Live derived status for a calendar month combining evaluation date,
/// persisted check-in outcome, and current month compliance issues.
enum MonthCheckinStatus {
  future,
  open,
  needsReview,
  upToDate,
  noExpensesConfirmed,
  closedWithIssues;

  bool get isUpToDate =>
      this == MonthCheckinStatus.upToDate ||
      this == MonthCheckinStatus.noExpensesConfirmed;

  bool get isClosed =>
      this == MonthCheckinStatus.upToDate ||
      this == MonthCheckinStatus.noExpensesConfirmed ||
      this == MonthCheckinStatus.closedWithIssues;

  bool get isFuture => this == MonthCheckinStatus.future;
}

/// Live monthly check-in report scoped strictly to `(year, month)`.
@freezed
abstract class MonthCheckinReport with _$MonthCheckinReport {
  const factory MonthCheckinReport({
    required int year,
    required int month,
    required MonthCheckinStatus status,
    required int expenseCount,
    required int totalAmountInCents,
    required int withReceiptCount,
    MonthlyCheckinOutcome? outcome,
    DateTime? completedAt,
    @Default([]) List<MissingReceiptIssue> missingReceipts,
    @Default([]) List<MissingProviderInfoIssue> missingProviderInfo,
    @Default([]) List<PendingRecurringIssue> pendingRecurring,
    @Default([]) List<DuplicateExpenseGroup> duplicateGroups,
  }) = _MonthCheckinReport;

  const MonthCheckinReport._();

  int get totalIssues =>
      missingReceipts.length +
      missingProviderInfo.length +
      pendingRecurring.length +
      duplicateGroups.length;

  bool get hasIssues => totalIssues > 0;

  bool get canConfirmNoExpenses =>
      !status.isFuture && expenseCount == 0 && pendingRecurring.isEmpty;

  double get receiptCoverage =>
      expenseCount == 0 ? 0.0 : withReceiptCount / expenseCount;

  bool get hasStoredCheckin => outcome != null;
}

/// Twelve-month calendar overview (`Jan`..`Dez`) for a fiscal year.
@freezed
abstract class AnnualCheckinOverview with _$AnnualCheckinOverview {
  const factory AnnualCheckinOverview({
    required int fiscalYear,
    required List<MonthCheckinReport> months,
    required int upToDateCount,
    required int eligibleMonthCount,
  }) = _AnnualCheckinOverview;
}
