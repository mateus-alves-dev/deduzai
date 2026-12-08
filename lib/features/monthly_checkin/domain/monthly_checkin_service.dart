import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/features/monthly_checkin/domain/models/monthly_checkin_models.dart';
import 'package:deduzai/features/tax_readiness/domain/compliance_checks.dart';

/// Pure-Dart domain service computing live monthly check-in reports and
/// 12-month fiscal year readiness overviews.
class MonthlyCheckinService {
  const MonthlyCheckinService();

  static ({int year, int month}) previousMonthOf(int year, int month) =>
      month == 1
          ? (year: year - 1, month: 12)
          : (year: year, month: month - 1);

  /// Selects at most one actionable month to highlight on the Home card so
  /// users are never overwhelmed by older historical backlog.
  static MonthCheckinReport? resolveHomeActionableMonth({
    required MonthCheckinReport priorMonth,
    required MonthCheckinReport currentMonth,
    required DateTime asOf,
  }) {
    if (!priorMonth.status.isClosed) {
      return priorMonth;
    }
    if (!currentMonth.status.isClosed) {
      final lastDay = DateTime(asOf.year, asOf.month + 1, 0).day;
      final daysRemaining = lastDay - asOf.day;
      if (currentMonth.hasIssues || daysRemaining < 7) {
        return currentMonth;
      }
    }
    return null;
  }

  MonthCheckinReport evaluateMonth({
    required int year,
    required int month,
    required List<Expense> expenses,
    required Map<String, List<String>> receiptPathsByExpenseId,
    required List<RecurringExpense> recurringTemplates,
    required bool Function(String path) fileExists,
    MonthlyCheckin? storedCheckin,
    DateTime? asOf,
  }) {
    final evalDate = asOf ?? DateTime.now();
    final isFuture =
        year > evalDate.year ||
        (year == evalDate.year && month > evalDate.month);

    if (isFuture) {
      return MonthCheckinReport(
        year: year,
        month: month,
        status: MonthCheckinStatus.future,
        expenseCount: 0,
        totalAmountInCents: 0,
        withReceiptCount: 0,
      );
    }

    final monthExpenses =
        expenses
            .where(
              (e) =>
                  e.deletedAt == null &&
                  e.date.year == year &&
                  e.date.month == month,
            )
            .toList()
          ..sort((a, b) {
            final byDate = b.date.compareTo(a.date);
            if (byDate != 0) return byDate;
            return b.createdAt.compareTo(a.createdAt);
          });

    final monthStart = DateTime(year, month);
    final monthEnd = DateTime(year, month + 1, 0, 23, 59, 59);
    final asOfEnd = DateTime(
      evalDate.year,
      evalDate.month,
      evalDate.day,
      23,
      59,
      59,
    );
    final cutoff = asOfEnd.isBefore(monthEnd) ? asOfEnd : monthEnd;

    final missingReceipts = ComplianceChecks.findMissingReceipts(
      expenses: monthExpenses,
      receiptPathsByExpenseId: receiptPathsByExpenseId,
      fileExists: fileExists,
    );
    final missingProviderInfo =
        ComplianceChecks.findMissingProviderInfo(monthExpenses).issues;
    final duplicateGroups = ComplianceChecks.findDuplicateGroups(monthExpenses);
    final pendingRecurring = ComplianceChecks.findPendingRecurring(
      recurringTemplates: recurringTemplates,
      windowStart: monthStart,
      cutoff: cutoff,
    );

    final totalAmountInCents = monthExpenses.fold<int>(
      0,
      (sum, e) => sum + e.amountInCents,
    );
    final withReceiptCount = monthExpenses.length - missingReceipts.length;
    final hasIssues =
        missingReceipts.isNotEmpty ||
        missingProviderInfo.isNotEmpty ||
        duplicateGroups.isNotEmpty ||
        pendingRecurring.isNotEmpty;

    final parsedOutcome =
        MonthlyCheckinOutcome.tryParse(storedCheckin?.outcome);
    final MonthCheckinStatus status;
    var effectiveOutcome = parsedOutcome;
    var effectiveCompletedAt = storedCheckin?.completedAt;

    switch (parsedOutcome) {
      case null:
        status = hasIssues
            ? MonthCheckinStatus.needsReview
            : MonthCheckinStatus.open;
      case MonthlyCheckinOutcome.noExpenses:
        if (monthExpenses.isEmpty && pendingRecurring.isEmpty) {
          status = MonthCheckinStatus.noExpensesConfirmed;
        } else {
          // A later expense or due recurrence invalidates the quiet-month
          // confirmation so the user reviews and closes normally.
          status = hasIssues
              ? MonthCheckinStatus.needsReview
              : MonthCheckinStatus.open;
          effectiveOutcome = null;
          effectiveCompletedAt = null;
        }
      case MonthlyCheckinOutcome.completed:
        status = hasIssues
            ? MonthCheckinStatus.closedWithIssues
            : MonthCheckinStatus.upToDate;
    }

    return MonthCheckinReport(
      year: year,
      month: month,
      status: status,
      outcome: effectiveOutcome,
      completedAt: effectiveCompletedAt,
      expenseCount: monthExpenses.length,
      totalAmountInCents: totalAmountInCents,
      withReceiptCount: withReceiptCount,
      missingReceipts: missingReceipts,
      missingProviderInfo: missingProviderInfo,
      pendingRecurring: pendingRecurring,
      duplicateGroups: duplicateGroups,
    );
  }

  AnnualCheckinOverview evaluateYear({
    required int fiscalYear,
    required List<Expense> expenses,
    required Map<String, List<String>> receiptPathsByExpenseId,
    required List<RecurringExpense> recurringTemplates,
    required List<MonthlyCheckin> checkins,
    required bool Function(String path) fileExists,
    DateTime? asOf,
  }) {
    final checkinsByMonth = <int, MonthlyCheckin>{
      for (final c in checkins)
        if (c.year == fiscalYear) c.month: c,
    };

    final months = List<MonthCheckinReport>.generate(12, (index) {
      final month = index + 1;
      return evaluateMonth(
        year: fiscalYear,
        month: month,
        expenses: expenses,
        receiptPathsByExpenseId: receiptPathsByExpenseId,
        recurringTemplates: recurringTemplates,
        storedCheckin: checkinsByMonth[month],
        fileExists: fileExists,
        asOf: asOf,
      );
    });

    final upToDateCount = months.where((m) => m.status.isUpToDate).length;
    final eligibleMonthCount = months.where((m) => !m.status.isFuture).length;

    return AnnualCheckinOverview(
      fiscalYear: fiscalYear,
      months: months,
      upToDateCount: upToDateCount,
      eligibleMonthCount: eligibleMonthCount,
    );
  }
}
