import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/domain/models/category.dart';
import 'package:deduzai/core/domain/models/recurrence_frequency.dart';
import 'package:deduzai/features/monthly_checkin/domain/models/monthly_checkin_models.dart';
import 'package:deduzai/features/monthly_checkin/domain/monthly_checkin_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const service = MonthlyCheckinService();

  Expense makeExpense({
    required String id,
    required DateTime date,
    DeductionCategory category = DeductionCategory.saude,
    int amountInCents = 20000,
    String? cnpj = '11222333000181',
    String? beneficiario = 'Clínica Vida',
    String? receiptPath,
    DateTime? deletedAt,
  }) {
    return Expense(
      id: id,
      date: date,
      category: category.name,
      amountInCents: amountInCents,
      description: 'Gasto $id',
      receiptPath: receiptPath,
      cnpj: cnpj,
      beneficiario: beneficiario,
      origem: 'MANUAL',
      createdAt: date,
      deletedAt: deletedAt,
    );
  }

  RecurringExpense makeRecurring({
    required String id,
    required DateTime nextDueDate,
    DateTime? referenceDate,
    bool isActive = true,
    DateTime? deletedAt,
  }) {
    final refDate = referenceDate ?? DateTime(2026, 1, 10);
    return RecurringExpense(
      id: id,
      description: 'Plano de Saúde',
      amountInCents: 65000,
      category: DeductionCategory.saude.name,
      frequency: RecurrenceFrequency.mensal.value,
      dayOfMonth: nextDueDate.day,
      referenceDate: refDate,
      nextDueDate: nextDueDate,
      isActive: isActive,
      createdAt: refDate,
      deletedAt: deletedAt,
    );
  }

  MonthlyCheckin makeCheckin({
    required int year,
    required int month,
    required String outcome,
  }) {
    final now = DateTime(year, month, 28);
    return MonthlyCheckin(
      year: year,
      month: month,
      outcome: outcome,
      completedAt: now,
      updatedAt: now,
    );
  }

  group('MonthlyCheckinService.evaluateMonth', () {
    test('marks future month as future regardless of stored record', () {
      final report = service.evaluateMonth(
        year: 2026,
        month: 12,
        expenses: const [],
        receiptPathsByExpenseId: const {},
        recurringTemplates: const [],
        storedCheckin: makeCheckin(
          year: 2026,
          month: 12,
          outcome: 'completed',
        ),
        fileExists: (_) => true,
        asOf: DateTime(2026, 11, 20),
      );

      expect(report.status, MonthCheckinStatus.future);
      expect(report.canConfirmNoExpenses, isFalse);
      expect(report.status.isFuture, isTrue);
    });

    test(
      'scopes expenses, missing receipts, provider info, and duplicates '
      'strictly to target month',
      () {
      final novValid = makeExpense(
        id: 'nov-1',
        date: DateTime(2026, 11, 5),
        receiptPath: '/r/nov1.jpg',
      );
      final novNoReceipt = makeExpense(
        id: 'nov-2',
        date: DateTime(2026, 11, 12),
        cnpj: null,
      );
      final novDeleted = makeExpense(
        id: 'nov-del',
        date: DateTime(2026, 11, 14),
        deletedAt: DateTime(2026, 11, 15),
      );
      final octNoReceipt = makeExpense(
        id: 'oct-1',
        date: DateTime(2026, 10, 20),
      );
      final decNoReceipt = makeExpense(
        id: 'dec-1',
        date: DateTime(2026, 12, 2),
      );

      final report = service.evaluateMonth(
        year: 2026,
        month: 11,
        expenses: [
          novValid,
          novNoReceipt,
          novDeleted,
          octNoReceipt,
          decNoReceipt,
        ],
        receiptPathsByExpenseId: const {},
        recurringTemplates: const [],
        fileExists: (p) => p == '/r/nov1.jpg',
        asOf: DateTime(2026, 12, 6),
      );

      expect(report.expenseCount, 2);
      expect(report.withReceiptCount, 1);
      expect(report.totalAmountInCents, 40000);
      expect(report.receiptCoverage, 0.5);
      expect(report.missingReceipts.map((i) => i.expense.id), ['nov-2']);
      expect(report.missingProviderInfo.map((i) => i.expense.id), ['nov-2']);
      expect(report.status, MonthCheckinStatus.needsReview);
      expect(report.canConfirmNoExpenses, isFalse);
    });

    test(
      'caps recurring due occurrences at asOf for current month and includes '
      'month end for past month',
      () {
      final decFutureDue = makeRecurring(
        id: 'rec-dec-future',
        nextDueDate: DateTime(2026, 12, 20),
      );
      final novOverdue = makeRecurring(
        id: 'rec-nov-overdue',
        nextDueDate: DateTime(2026, 11, 28),
      );

      final decReport = service.evaluateMonth(
        year: 2026,
        month: 12,
        expenses: const [],
        receiptPathsByExpenseId: const {},
        recurringTemplates: [decFutureDue],
        fileExists: (_) => true,
        asOf: DateTime(2026, 12, 6),
      );
      expect(decReport.pendingRecurring, isEmpty);
      expect(decReport.status, MonthCheckinStatus.open);
      expect(decReport.canConfirmNoExpenses, isTrue);

      final novReport = service.evaluateMonth(
        year: 2026,
        month: 11,
        expenses: const [],
        receiptPathsByExpenseId: const {},
        recurringTemplates: [novOverdue],
        fileExists: (_) => true,
        asOf: DateTime(2026, 12, 6),
      );
      expect(novReport.pendingRecurring, hasLength(1));
      expect(novReport.status, MonthCheckinStatus.needsReview);
      expect(novReport.canConfirmNoExpenses, isFalse);
    });

    test(
      'live status downgrades and auto-upgrades around completed check-ins',
      () {
      final cleanExpense = makeExpense(
        id: 'e1',
        date: DateTime(2026, 11, 5),
        receiptPath: '/r/e1.jpg',
      );
      final completed = makeCheckin(
        year: 2026,
        month: 11,
        outcome: 'completed',
      );

      // 1. Closed without issues -> upToDate
      var report = service.evaluateMonth(
        year: 2026,
        month: 11,
        expenses: [cleanExpense],
        receiptPathsByExpenseId: const {},
        recurringTemplates: const [],
        storedCheckin: completed,
        fileExists: (p) => p == '/r/e1.jpg',
        asOf: DateTime(2026, 12, 6),
      );
      expect(report.status, MonthCheckinStatus.upToDate);

      // 2. Adding receiptless expense later downgrades to closedWithIssues
      final lateReceiptless = makeExpense(
        id: 'e2',
        date: DateTime(2026, 11, 18),
      );
      report = service.evaluateMonth(
        year: 2026,
        month: 11,
        expenses: [cleanExpense, lateReceiptless],
        receiptPathsByExpenseId: const {},
        recurringTemplates: const [],
        storedCheckin: completed,
        fileExists: (p) => p == '/r/e1.jpg',
        asOf: DateTime(2026, 12, 6),
      );
      expect(report.status, MonthCheckinStatus.closedWithIssues);

      // 3. Resolving missing receipt upgrades automatically back to upToDate
      report = service.evaluateMonth(
        year: 2026,
        month: 11,
        expenses: [cleanExpense, lateReceiptless],
        receiptPathsByExpenseId: {
          'e2': ['/r/e2.pdf'],
        },
        recurringTemplates: const [],
        storedCheckin: completed,
        fileExists: (_) => true,
        asOf: DateTime(2026, 12, 6),
      );
      expect(report.status, MonthCheckinStatus.upToDate);
    });

    test(
      'no_expenses confirmation is honored when empty and invalidated if '
      'expense or due recurrence appears',
      () {
      final noExp = makeCheckin(year: 2026, month: 10, outcome: 'no_expenses');

      var report = service.evaluateMonth(
        year: 2026,
        month: 10,
        expenses: const [],
        receiptPathsByExpenseId: const {},
        recurringTemplates: const [],
        storedCheckin: noExp,
        fileExists: (_) => true,
        asOf: DateTime(2026, 12, 6),
      );
      expect(report.status, MonthCheckinStatus.noExpensesConfirmed);
      expect(report.status.isUpToDate, isTrue);

      // Adding a valid expense transitions out of noExpensesConfirmed to open
      final validExp = makeExpense(
        id: 'oct-valid',
        date: DateTime(2026, 10, 5),
        receiptPath: '/r/oct.jpg',
      );
      report = service.evaluateMonth(
        year: 2026,
        month: 10,
        expenses: [validExp],
        receiptPathsByExpenseId: const {},
        recurringTemplates: const [],
        storedCheckin: noExp,
        fileExists: (_) => true,
        asOf: DateTime(2026, 12, 6),
      );
      expect(report.status, MonthCheckinStatus.open);

      // Adding a receiptless expense transitions to needsReview
      final invalidExp = makeExpense(
        id: 'oct-bad',
        date: DateTime(2026, 10, 5),
      );
      report = service.evaluateMonth(
        year: 2026,
        month: 10,
        expenses: [invalidExp],
        receiptPathsByExpenseId: const {},
        recurringTemplates: const [],
        storedCheckin: noExp,
        fileExists: (_) => true,
        asOf: DateTime(2026, 12, 6),
      );
      expect(report.status, MonthCheckinStatus.needsReview);
    });
  });

  group('MonthlyCheckinService.evaluateYear & helpers', () {
    test(
      'evaluateYear counts upToDate and noExpensesConfirmed toward '
      'upToDateCount',
      () {
      final overview = service.evaluateYear(
        fiscalYear: 2026,
        expenses: [
          makeExpense(
            id: 'jan-1',
            date: DateTime(2026, 1, 10),
            receiptPath: '/r/jan.jpg',
          ),
        ],
        receiptPathsByExpenseId: const {},
        recurringTemplates: const [],
        checkins: [
          makeCheckin(year: 2026, month: 1, outcome: 'completed'),
          makeCheckin(year: 2026, month: 2, outcome: 'no_expenses'),
          makeCheckin(year: 2026, month: 3, outcome: 'completed'),
        ],
        fileExists: (_) => true,
        asOf: DateTime(2026, 5, 10),
      );

      expect(overview.months, hasLength(12));
      expect(overview.upToDateCount, 3);
      expect(overview.eligibleMonthCount, 5);
      expect(overview.months[0].status, MonthCheckinStatus.upToDate);
      expect(overview.months[1].status, MonthCheckinStatus.noExpensesConfirmed);
      expect(overview.months[3].status, MonthCheckinStatus.open);
      expect(overview.months[5].status, MonthCheckinStatus.future);
    });

    test(
      'previousMonthOf rolls over from January to December of prior year',
      () {
      expect(
        MonthlyCheckinService.previousMonthOf(2027, 1),
        (year: 2026, month: 12),
      );
      expect(
        MonthlyCheckinService.previousMonthOf(2026, 12),
        (year: 2026, month: 11),
      );
    });

    test(
      'resolveHomeActionableMonth prioritizes unclosed prior month over '
      'current month',
      () {
      final priorOpen = service.evaluateMonth(
        year: 2026,
        month: 11,
        expenses: const [],
        receiptPathsByExpenseId: const {},
        recurringTemplates: const [],
        fileExists: (_) => true,
        asOf: DateTime(2026, 12, 6),
      );
      final currentOpen = service.evaluateMonth(
        year: 2026,
        month: 12,
        expenses: const [],
        receiptPathsByExpenseId: const {},
        recurringTemplates: const [],
        fileExists: (_) => true,
        asOf: DateTime(2026, 12, 6),
      );

      // Prior unclosed takes priority
      expect(
        MonthlyCheckinService.resolveHomeActionableMonth(
          priorMonth: priorOpen,
          currentMonth: currentOpen,
          asOf: DateTime(2026, 12, 6),
        )?.month,
        11,
      );

      // Once prior is closed, early current month with 0 issues returns null
      final priorClosed = priorOpen.copyWith(
        status: MonthCheckinStatus.noExpensesConfirmed,
      );
      expect(
        MonthlyCheckinService.resolveHomeActionableMonth(
          priorMonth: priorClosed,
          currentMonth: currentOpen,
          asOf: DateTime(2026, 12, 6),
        ),
        isNull,
      );

      // Current month within final 7 days of December (Dec 25..31) surfaces
      expect(
        MonthlyCheckinService.resolveHomeActionableMonth(
          priorMonth: priorClosed,
          currentMonth: currentOpen,
          asOf: DateTime(2026, 12, 25),
        )?.month,
        12,
      );

      // Current month early in month with issues surfaces
      final currentWithIssues = currentOpen.copyWith(
        status: MonthCheckinStatus.needsReview,
        missingProviderInfo: const [],
      );
      // Use real issue via evaluateMonth
      final decWithMissing = service.evaluateMonth(
        year: 2026,
        month: 12,
        expenses: [makeExpense(id: 'd1', date: DateTime(2026, 12, 3))],
        receiptPathsByExpenseId: const {},
        recurringTemplates: const [],
        fileExists: (_) => true,
        asOf: DateTime(2026, 12, 6),
      );
      expect(currentWithIssues.hasIssues, isFalse);
      expect(
        MonthlyCheckinService.resolveHomeActionableMonth(
          priorMonth: priorClosed,
          currentMonth: decWithMissing,
          asOf: DateTime(2026, 12, 6),
        )?.month,
        12,
      );
    });
  });
}
