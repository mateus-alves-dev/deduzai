import 'dart:math' as math;

import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/features/tax_readiness/domain/compliance_checks.dart';
import 'package:deduzai/features/tax_readiness/domain/models/tax_readiness_report.dart';

/// Pure Dart pre-filing compliance audit service evaluating expenses, receipts,
/// and recurring templates for a given Brazilian fiscal year.
class TaxReadinessAuditService {
  const TaxReadinessAuditService();

  /// Maximum recurring occurrences collected per template in a single fiscal
  /// year (accommodates up to 53 weekly occurrences while preventing runaway
  /// loops).
  static const int maxRecurringOccurrencesPerYear =
      ComplianceChecks.maxRecurringOccurrencesPerWindow;

  TaxReadinessReport audit({
    required int fiscalYear,
    required List<Expense> expenses,
    required Map<String, List<String>> receiptPathsByExpenseId,
    required List<RecurringExpense> recurringTemplates,
    required bool Function(String path) fileExists,
    DateTime? asOf,
  }) {
    final auditedExpenses =
        expenses
            .where((e) => e.deletedAt == null && e.date.year == fiscalYear)
            .toList()
          ..sort((a, b) {
            final byDate = b.date.compareTo(a.date);
            if (byDate != 0) return byDate;
            return b.createdAt.compareTo(a.createdAt);
          });

    // 1. Missing or inaccessible receipts
    final missingReceipts = ComplianceChecks.findMissingReceipts(
      expenses: auditedExpenses,
      receiptPathsByExpenseId: receiptPathsByExpenseId,
      fileExists: fileExists,
    );

    // 2. Saúde / Educação provider identification check
    final providerResult =
        ComplianceChecks.findMissingProviderInfo(auditedExpenses);
    final missingProviderInfo = providerResult.issues;
    final saudeEducacaoCount = providerResult.saudeEducacaoCount;

    // 3. Pending recurring occurrences within fiscalYear
    final evalDate = asOf ?? DateTime.now();
    final yearStart = DateTime(fiscalYear);
    final yearEnd = DateTime(fiscalYear, 12, 31, 23, 59, 59);
    final asOfEnd = DateTime(
      evalDate.year,
      evalDate.month,
      evalDate.day,
      23,
      59,
      59,
    );
    final cutoff = asOfEnd.isBefore(yearEnd) ? asOfEnd : yearEnd;

    final activeTemplates = recurringTemplates
        .where((t) => t.deletedAt == null && t.isActive)
        .toList();

    final eligibleRecurringCount = cutoff.isBefore(yearStart)
        ? 0
        : activeTemplates
              .where((t) => t.referenceDate.year <= fiscalYear)
              .length;

    final pendingRecurring = ComplianceChecks.findPendingRecurring(
      recurringTemplates: activeTemplates,
      windowStart: yearStart,
      cutoff: cutoff,
    );

    // 4. Potential duplicate expenses (same calendar day, amount, category)
    final duplicateGroups = ComplianceChecks.findDuplicateGroups(
      auditedExpenses,
    );

    // Empty fiscal year with no pending recurring items -> neutral empty state.
    if (auditedExpenses.isEmpty && pendingRecurring.isEmpty) {
      return TaxReadinessReport(
        fiscalYear: fiscalYear,
        score: 100,
        evaluatedExpenseCount: 0,
        isEmpty: true,
      );
    }

    // 5. Readiness score calculation
    final receiptChecks = auditedExpenses.length;
    final receiptFailed = missingReceipts.length;

    final providerChecks = saudeEducacaoCount;
    final providerFailed = missingProviderInfo.length;

    final duplicateChecks = auditedExpenses.length;
    final duplicateFailed = duplicateGroups.fold<int>(
      0,
      (sum, g) => sum + (g.expenses.length - 1),
    );

    final recurringChecks = cutoff.isBefore(yearStart)
        ? 0
        : math.max(eligibleRecurringCount, pendingRecurring.length);
    final recurringFailed = pendingRecurring.length;

    final totalChecks =
        receiptChecks + providerChecks + duplicateChecks + recurringChecks;
    final failedChecks =
        receiptFailed + providerFailed + duplicateFailed + recurringFailed;

    final rawScore = totalChecks == 0
        ? 100
        : (((totalChecks - failedChecks) / totalChecks) * 100)
              .round()
              .clamp(0, 100);
    final score = (failedChecks > 0 && rawScore == 100) ? 99 : rawScore;

    return TaxReadinessReport(
      fiscalYear: fiscalYear,
      score: score,
      evaluatedExpenseCount: auditedExpenses.length,
      isEmpty: false,
      missingReceipts: missingReceipts,
      missingProviderInfo: missingProviderInfo,
      pendingRecurring: pendingRecurring,
      duplicateGroups: duplicateGroups,
    );
  }

  /// Collects all non-blank candidate receipt file paths for [expense] from
  /// both the `Receipts` table map and the legacy `expense.receiptPath` column.
  static List<String> candidateReceiptPathsFor(
    Expense expense,
    Map<String, List<String>> receiptPathsByExpenseId,
  ) => ComplianceChecks.candidateReceiptPathsFor(
    expense,
    receiptPathsByExpenseId,
  );
}
