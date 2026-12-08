import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/domain/models/category.dart';
import 'package:deduzai/core/domain/models/recurrence_frequency.dart';
import 'package:deduzai/features/recurring_expenses/domain/recurring_expense_service.dart';
import 'package:deduzai/features/tax_readiness/domain/models/tax_readiness_report.dart';

/// Shared pure-Dart compliance inspection helpers reused by both annual
/// readiness audits and monthly check-ins.
abstract final class ComplianceChecks {
  static const int maxRecurringOccurrencesPerWindow = 60;
  static const int maxTotalCadenceSteps = 1000;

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

  static List<MissingReceiptIssue> findMissingReceipts({
    required List<Expense> expenses,
    required Map<String, List<String>> receiptPathsByExpenseId,
    required bool Function(String path) fileExists,
  }) {
    final missingReceipts = <MissingReceiptIssue>[];
    for (final expense in expenses) {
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
    return missingReceipts;
  }

  static ({
    List<MissingProviderInfoIssue> issues,
    int saudeEducacaoCount,
  }) findMissingProviderInfo(List<Expense> expenses) {
    final issues = <MissingProviderInfoIssue>[];
    var saudeEducacaoCount = 0;

    for (final expense in expenses) {
      final category = tryParseCategory(expense.category);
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
        issues.add(
          MissingProviderInfoIssue(
            expense: expense,
            missingCnpj: missingCnpj,
            missingBeneficiario: missingBeneficiario,
          ),
        );
      }
    }

    return (issues: issues, saudeEducacaoCount: saudeEducacaoCount);
  }

  static List<PendingRecurringIssue> findPendingRecurring({
    required List<RecurringExpense> recurringTemplates,
    required DateTime windowStart,
    required DateTime cutoff,
    int maxOccurrences = maxRecurringOccurrencesPerWindow,
    int maxCadenceSteps = maxTotalCadenceSteps,
  }) {
    if (cutoff.isBefore(windowStart)) {
      return const [];
    }

    final pending = <PendingRecurringIssue>[];
    for (final template in recurringTemplates) {
      if (template.deletedAt != null || !template.isActive) continue;
      final dueDates = collectDueDatesInWindow(
        template: template,
        windowStart: windowStart,
        cutoff: cutoff,
        maxOccurrences: maxOccurrences,
        maxCadenceSteps: maxCadenceSteps,
      );
      if (dueDates.isNotEmpty) {
        pending.add(
          PendingRecurringIssue(template: template, dueDates: dueDates),
        );
      }
    }
    return pending;
  }

  static List<DateTime> collectDueDatesInWindow({
    required RecurringExpense template,
    required DateTime windowStart,
    required DateTime cutoff,
    int maxOccurrences = maxRecurringOccurrencesPerWindow,
    int maxCadenceSteps = maxTotalCadenceSteps,
  }) {
    var current = template.nextDueDate;
    final frequency = RecurrenceFrequency.fromValue(template.frequency);
    final dueDates = <DateTime>[];
    var steps = 0;

    while (!current.isAfter(cutoff) &&
        dueDates.length < maxOccurrences &&
        steps < maxCadenceSteps) {
      if (!current.isBefore(windowStart)) {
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

  static List<DuplicateExpenseGroup> findDuplicateGroups(
    List<Expense> expenses,
  ) {
    final buckets = <(int, int, int, int, String), List<Expense>>{};
    for (final expense in expenses) {
      final key = (
        expense.date.year,
        expense.date.month,
        expense.date.day,
        expense.amountInCents,
        expense.category,
      );
      buckets.putIfAbsent(key, () => []).add(expense);
    }

    final groups = <DuplicateExpenseGroup>[];
    for (final bucket in buckets.values) {
      if (bucket.length < 2) continue;
      final sorted = List<Expense>.of(bucket)
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      final first = sorted.first;
      groups.add(
        DuplicateExpenseGroup(
          date: DateTime(first.date.year, first.date.month, first.date.day),
          amountInCents: first.amountInCents,
          category: tryParseCategory(first.category) ?? DeductionCategory.saude,
          expenses: sorted,
        ),
      );
    }

    groups.sort((a, b) {
      final byDate = b.date.compareTo(a.date);
      if (byDate != 0) return byDate;
      return b.amountInCents.compareTo(a.amountInCents);
    });
    return groups;
  }

  static DeductionCategory? tryParseCategory(String raw) {
    for (final category in DeductionCategory.values) {
      if (category.name == raw) return category;
    }
    return null;
  }
}
