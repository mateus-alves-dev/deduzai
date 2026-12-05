import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/domain/models/category.dart';
import 'package:deduzai/core/domain/models/expense_origem.dart';
import 'package:deduzai/core/domain/models/recurrence_frequency.dart';
import 'package:deduzai/features/expense_entry/domain/expense_service.dart';
import 'package:deduzai/features/recurring_expenses/domain/recurring_expense_service.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('RecurringExpenseService.computeNextDueDate', () {
    test('semanal advances by 7 days', () {
      final next = RecurringExpenseService.computeNextDueDate(
        frequency: RecurrenceFrequency.semanal,
        referenceDate: DateTime(2025, 1, 5),
        from: DateTime(2025, 1, 5),
      );
      expect(next, DateTime(2025, 1, 12));
    });

    test('quinzenal walks forward in 14-day steps from referenceDate', () {
      final singleStep = RecurringExpenseService.computeNextDueDate(
        frequency: RecurrenceFrequency.quinzenal,
        referenceDate: DateTime(2025),
        from: DateTime(2025),
      );
      expect(singleStep, DateTime(2025, 1, 15));

      final multiStep = RecurringExpenseService.computeNextDueDate(
        frequency: RecurrenceFrequency.quinzenal,
        referenceDate: DateTime(2025),
        from: DateTime(2025, 2, 10),
      );
      // Jan 1 -> Jan 15 -> Jan 29 -> Feb 12 (strictly after Feb 10)
      expect(multiStep, DateTime(2025, 2, 12));
    });

    test('mensal handles month-end clamping, leap years, rollover, custom day',
        () {
      // Non-leap Feb clamping: Jan 31 -> Feb 28, 2025
      expect(
        RecurringExpenseService.computeNextDueDate(
          frequency: RecurrenceFrequency.mensal,
          referenceDate: DateTime(2025, 1, 31),
          from: DateTime(2025, 1, 31),
        ),
        DateTime(2025, 2, 28),
      );

      // Leap Feb clamping: Jan 31 -> Feb 29, 2024
      expect(
        RecurringExpenseService.computeNextDueDate(
          frequency: RecurrenceFrequency.mensal,
          referenceDate: DateTime(2024, 1, 31),
          from: DateTime(2024, 1, 31),
        ),
        DateTime(2024, 2, 29),
      );

      // 30-day month clamping: Mar 31 -> Apr 30
      expect(
        RecurringExpenseService.computeNextDueDate(
          frequency: RecurrenceFrequency.mensal,
          referenceDate: DateTime(2025, 1, 31),
          from: DateTime(2025, 3, 31),
        ),
        DateTime(2025, 4, 30),
      );

      // Dec -> Jan year rollover
      expect(
        RecurringExpenseService.computeNextDueDate(
          frequency: RecurrenceFrequency.mensal,
          referenceDate: DateTime(2025, 1, 15),
          from: DateTime(2025, 12, 15),
        ),
        DateTime(2026, 1, 15),
      );

      // Custom dayOfMonth overrides referenceDate.day
      expect(
        RecurringExpenseService.computeNextDueDate(
          frequency: RecurrenceFrequency.mensal,
          referenceDate: DateTime(2025, 1, 5),
          from: DateTime(2025, 3, 10),
          dayOfMonth: 20,
        ),
        DateTime(2025, 3, 20),
      );
    });

    test('anual advances yearly and clamps Feb 29 on non-leap years', () {
      expect(
        RecurringExpenseService.computeNextDueDate(
          frequency: RecurrenceFrequency.anual,
          referenceDate: DateTime(2024, 2, 29),
          from: DateTime(2024, 2, 29),
        ),
        DateTime(2025, 2, 28),
      );

      expect(
        RecurringExpenseService.computeNextDueDate(
          frequency: RecurrenceFrequency.anual,
          referenceDate: DateTime(2025, 6, 10),
          from: DateTime(2025, 6, 10),
        ),
        DateTime(2026, 6, 10),
      );
    });
  });

  group('RecurringExpenseService DB lifecycle', () {
    late AppDatabase db;
    late RecurringExpenseService service;
    late DateTime currentNow;

    setUp(() {
      db = AppDatabase.forTesting(NativeDatabase.memory());
      currentNow = DateTime(2025, 5, 20, 10);
      final expenseService = ExpenseService(db.expenseDao, db.receiptDao);
      service = RecurringExpenseService(
        db.recurringExpenseDao,
        expenseService,
        clock: () => currentNow,
      );
    });

    tearDown(() async {
      await db.close();
    });

    test('createTemplate and updateTemplate persist and modify template',
        () async {
      final id = await service.createTemplate(
        description: 'Plano de Saúde',
        amountInCents: 65000,
        category: DeductionCategory.saude,
        frequency: RecurrenceFrequency.mensal,
        referenceDate: DateTime(2025, 5, 10),
        dayOfMonth: 10,
        beneficiario: 'Unimed',
        cnpj: '12345678000190',
      );

      final created = await db.recurringExpenseDao.getById(id);
      expect(created, isNotNull);
      expect(created!.description, 'Plano de Saúde');
      expect(created.nextDueDate, DateTime(2025, 5, 10));
      expect(created.isActive, isTrue);

      await service.updateTemplate(
        existing: created,
        description: 'Plano de Saúde Família',
        amountInCents: 85000,
        category: DeductionCategory.saude,
        frequency: RecurrenceFrequency.mensal,
        referenceDate: DateTime(2025, 5, 10),
        dayOfMonth: 15,
        beneficiario: 'Unimed Nacional',
        cnpj: '12345678000190',
        isActive: false,
      );

      final updated = (await db.recurringExpenseDao.getById(id))!;
      expect(updated.description, 'Plano de Saúde Família');
      expect(updated.amountInCents, 85000);
      expect(updated.dayOfMonth, 15);
      expect(updated.beneficiario, 'Unimed Nacional');
      expect(updated.isActive, isFalse);
    });

    test('registerOccurrence creates RECORRENTE expense and advances nextDue',
        () async {
      final id = await service.createTemplate(
        description: 'Terapia',
        amountInCents: 30000,
        category: DeductionCategory.saude,
        frequency: RecurrenceFrequency.mensal,
        referenceDate: DateTime(2025, 4, 10),
        beneficiario: 'Dra. Maria',
      );
      final template = (await db.recurringExpenseDao.getById(id))!;

      await service.registerOccurrence(
        template,
        forDate: DateTime(2025, 4, 10),
      );

      final expenses = await db.expenseDao.getAll();
      expect(expenses, hasLength(1));
      expect(expenses.single.origem, ExpenseOrigem.recorrente.value);
      expect(expenses.single.date, DateTime(2025, 4, 10));
      expect(expenses.single.beneficiario, 'Dra. Maria');

      final updated = (await db.recurringExpenseDao.getById(id))!;
      expect(updated.nextDueDate, DateTime(2025, 5, 10));
    });

    test('registerAllPending catches up all overdue occurrences', () async {
      // Today is 2025-05-20; overdue dates: Mar 10, Apr 10, May 10 -> 3 items.
      final id = await service.createTemplate(
        description: 'Escola',
        amountInCents: 120000,
        category: DeductionCategory.educacao,
        frequency: RecurrenceFrequency.mensal,
        referenceDate: DateTime(2025, 3, 10),
      );
      final template = (await db.recurringExpenseDao.getById(id))!;

      final count = await service.registerAllPending(template);

      expect(count, 3);
      final expenses = await db.expenseDao.getAll();
      expect(expenses, hasLength(3));
      expect(
        expenses.map((e) => e.date),
        unorderedEquals([
          DateTime(2025, 3, 10),
          DateTime(2025, 4, 10),
          DateTime(2025, 5, 10),
        ]),
      );

      final updated = (await db.recurringExpenseDao.getById(id))!;
      expect(updated.nextDueDate, DateTime(2025, 6, 10));
    });

    test('registerAllPending enforces 36-occurrence safety cap', () async {
      // 40+ overdue months (Jan 2022 -> May 2025 = 41 months).
      final id = await service.createTemplate(
        description: 'Antiga',
        amountInCents: 10000,
        category: DeductionCategory.saude,
        frequency: RecurrenceFrequency.mensal,
        referenceDate: DateTime(2022, 1, 10),
      );
      final template = (await db.recurringExpenseDao.getById(id))!;

      final count = await service.registerAllPending(template);

      expect(count, 36);
      final expenses = await db.expenseDao.getAll();
      expect(expenses, hasLength(36));
    });

    test('registerAllDueNow registers due active templates and skips others',
        () async {
      // Due active (2 occurrences: Apr 15, May 15)
      await service.createTemplate(
        description: 'Ativa Vencida',
        amountInCents: 20000,
        category: DeductionCategory.saude,
        frequency: RecurrenceFrequency.mensal,
        referenceDate: DateTime(2025, 4, 15),
      );

      // Inactive overdue (must be skipped)
      final inactiveId = await service.createTemplate(
        description: 'Inativa',
        amountInCents: 20000,
        category: DeductionCategory.saude,
        frequency: RecurrenceFrequency.mensal,
        referenceDate: DateTime(2025, 4, 15),
      );
      await service.deactivateTemplate(inactiveId);

      // Future active (must be skipped)
      await service.createTemplate(
        description: 'Futura',
        amountInCents: 20000,
        category: DeductionCategory.saude,
        frequency: RecurrenceFrequency.mensal,
        referenceDate: DateTime(2025, 6),
      );

      final total = await service.registerAllDueNow();
      expect(total, 2);

      final expenses = await db.expenseDao.getAll();
      expect(expenses, hasLength(2));
      expect(expenses.every((e) => e.description == 'Ativa Vencida'), isTrue);
    });

    test('activateTemplate, deactivateTemplate, and deleteTemplate work',
        () async {
      final id = await service.createTemplate(
        description: 'Previdência',
        amountInCents: 50000,
        category: DeductionCategory.previdenciaPrivada,
        frequency: RecurrenceFrequency.mensal,
        referenceDate: DateTime(2025, 5),
      );

      await service.deactivateTemplate(id);
      expect((await db.recurringExpenseDao.getById(id))!.isActive, isFalse);

      await service.activateTemplate(id);
      expect((await db.recurringExpenseDao.getById(id))!.isActive, isTrue);

      await service.deleteTemplate(id);
      expect(await db.recurringExpenseDao.getById(id), isNull);
    });

    test(
      'propagates dependentId to generated occurrences and preserves '
      'historical attribution when template is updated',
      () async {
        final id = await service.createTemplate(
          description: 'Mensalidade escolar',
          amountInCents: 110000,
          category: DeductionCategory.educacao,
          frequency: RecurrenceFrequency.mensal,
          referenceDate: DateTime(2025, 3, 10),
          dayOfMonth: 10,
          dependentId: 'dep-1',
        );

        final template = (await db.recurringExpenseDao.getById(id))!;
        expect(template.dependentId, 'dep-1');

        // Register first occurrence — inherits dep-1.
        await service.registerOccurrence(
          template,
          forDate: DateTime(2025, 3, 10),
        );

        // Update template attribution to dep-2.
        final afterFirst = (await db.recurringExpenseDao.getById(id))!;
        await service.updateTemplate(
          existing: afterFirst,
          description: afterFirst.description,
          amountInCents: afterFirst.amountInCents,
          category: DeductionCategory.educacao,
          frequency: RecurrenceFrequency.mensal,
          referenceDate: afterFirst.referenceDate,
          dayOfMonth: afterFirst.dayOfMonth,
          isActive: afterFirst.isActive,
          dependentId: 'dep-2',
        );

        // Register second occurrence — inherits dep-2.
        final updatedTemplate = (await db.recurringExpenseDao.getById(id))!;
        expect(updatedTemplate.dependentId, 'dep-2');
        await service.registerOccurrence(
          updatedTemplate,
          forDate: DateTime(2025, 4, 10),
        );

        final expenses = await db.expenseDao.getAll();
        expenses.sort((a, b) => a.date.compareTo(b.date));
        expect(expenses, hasLength(2));
        // Historical occurrence keeps dep-1; new occurrence uses dep-2.
        expect(expenses[0].date, DateTime(2025, 3, 10));
        expect(expenses[0].dependentId, 'dep-1');
        expect(expenses[1].date, DateTime(2025, 4, 10));
        expect(expenses[1].dependentId, 'dep-2');
      },
    );
  });
}
