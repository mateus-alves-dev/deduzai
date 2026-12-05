import 'dart:math' as math;

import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/domain/models/category.dart';
import 'package:deduzai/core/domain/models/recurrence_frequency.dart';
import 'package:deduzai/features/recurring_expenses/domain/recurring_expense_service.dart';
import 'package:deduzai/features/tax_readiness/domain/models/tax_readiness_report.dart';

/// Pure Dart pre-filing compliance audit service evaluating expenses, receipts,
/// and recurring templates for a given Brazilian fiscal year.
class TaxReadinessAuditService {
  const TaxReadinessAuditService();

  /// Maximum recurring occurrences collected per template in a single fiscal
  /// year (accommodates up to 53 weekly occurrences while preventing runaway
  /// loops).
  static const int maxRecurringOccurrencesPerYear = 60;

  /// Upper bound on total cadence steps when a template's `nextDueDate` begins
  /// before the audited fiscal year.
  static const int _maxTotalCadenceSteps = 1000;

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
    final missingReceipts = <MissingReceiptIssue>[];
    for (final expense in auditedExpenses) {
      final candidatePaths = candidateReceiptPathsFor(
        expense,
        receiptPathsByExpenseId,
      );
      if (candidatePaths.isEmpty) {
        missingReceipts.add(
          MissingReceiptIssue(
            expense: expense,
            reason: MissingReceiptReason.noReceiptAttached,
          ),
        );
      } else if (!candidatePaths.any(fileExists)) {
        missingReceipts.add(
          MissingReceiptIssue(
            expense: expense,
            reason: MissingReceiptReason.fileMissingOnDisk,
          ),
        );
      }
    }

    // 2. Saúde / Educação provider identification check
    final missingProviderInfo = <MissingProviderInfoIssue>[];
    var saudeEducacaoCount = 0;
    for (final expense in auditedExpenses) {
      final category = _tryParseCategory(expense.category);
      if (category != DeductionCategory.saude &&
          category != DeductionCategory.educacao) {
        continue;
      }
      saudeEducacaoCount++;
      final missingCnpj =
          expense.cnpj == null || expense.cnpj!.trim().isEmpty;
      final missingBeneficiario =
          expense.beneficiario == null || expense.beneficiario!.trim().isEmpty;
      if (missingCnpj || missingBeneficiario) {
        missingProviderInfo.add(
          MissingProviderInfoIssue(
            expense: expense,
            missingCnpj: missingCnpj,
            missingBeneficiario: missingBeneficiario,
          ),
        );
      }
    }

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

    final pendingRecurring = <PendingRecurringIssue>[];
    var eligibleRecurringCount = 0;

    if (!cutoff.isBefore(yearStart)) {
      eligibleRecurringCount = activeTemplates
          .where((t) => t.referenceDate.year <= fiscalYear)
          .length;

      for (final template in activeTemplates) {
        final dueDates = _collectDueDatesInWindow(
          template: template,
          yearStart: yearStart,
          cutoff: cutoff,
        );
        if (dueDates.isNotEmpty) {
          pendingRecurring.add(
            PendingRecurringIssue(template: template, dueDates: dueDates),
          );
        }
      }
    }

    // 4. Potential duplicate expenses (same calendar day, amount, category)
    final duplicateBuckets =
        <(int, int, int, int, String), List<Expense>>{};
    for (final expense in auditedExpenses) {
      final key = (
        expense.date.year,
        expense.date.month,
        expense.date.day,
        expense.amountInCents,
        expense.category,
      );
      duplicateBuckets.putIfAbsent(key, () => []).add(expense);
    }

    final duplicateGroups = <DuplicateExpenseGroup>[];
    for (final bucket in duplicateBuckets.values) {
      if (bucket.length < 2) continue;
      final sorted = List<Expense>.of(bucket)
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      final first = sorted.first;
      duplicateGroups.add(
        DuplicateExpenseGroup(
          date: DateTime(first.date.year, first.date.month, first.date.day),
          amountInCents: first.amountInCents,
          category:
              _tryParseCategory(first.category) ?? DeductionCategory.saude,
          expenses: sorted,
        ),
      );
    }
    duplicateGroups.sort((a, b) {
      final byDate = b.date.compareTo(a.date);
      if (byDate != 0) return byDate;
      return b.amountInCents.compareTo(a.amountInCents);
    });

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
  ) {
    final paths = <String>[];
    final dbPaths = receiptPathsByExpenseId[expense.id];
    if (dbPaths != null) {
      for (final path in dbPaths) {
        final trimmed = path.trim();
        if (trimmed.isNotEmpty) {
          paths.add(trimmed);
        }
      }
    }
    final legacyPath = expense.receiptPath?.trim();
    if (legacyPath != null && legacyPath.isNotEmpty) {
      paths.add(legacyPath);
    }
    return paths;
  }

  List<DateTime> _collectDueDatesInWindow({
    required RecurringExpense template,
    required DateTime yearStart,
    required DateTime cutoff,
  }) {
    var current = template.nextDueDate;
    final frequency = RecurrenceFrequency.fromValue(template.frequency);
    final dueDates = <DateTime>[];
    var steps = 0;

    while (!current.isAfter(cutoff) &&
        dueDates.length < maxRecurringOccurrencesPerYear &&
        steps < _maxTotalCadenceSteps) {
      if (!current.isBefore(yearStart)) {
        dueDates.add(current);
      }
      final next = RecurringExpenseService.computeNextDueDate(
        frequency: frequency,
        referenceDate: template.referenceDate,
        from: current,
        dayOfMonth: template.dayOfMonth,
      );
      if (!next.isAfter(current)) break;
      current = next;
      steps++;
    }

    return dueDates;
  }

  static DeductionCategory? _tryParseCategory(String raw) {
    for (final category in DeductionCategory.values) {
      if (category.name == raw) return category;
    }
    return null;
  }
}
