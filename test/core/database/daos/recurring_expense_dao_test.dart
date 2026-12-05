import 'package:deduzai/core/database/app_database.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  RecurringExpensesCompanion makeRecurring({
    required String id,
    required String description,
    required DateTime nextDueDate,
    String category = 'saude',
    String frequency = 'mensal',
    int amountInCents = 45000,
    bool isActive = true,
  }) {
    final now = DateTime(2025);
    return RecurringExpensesCompanion.insert(
      id: id,
      description: description,
      amountInCents: amountInCents,
      category: category,
      frequency: frequency,
      referenceDate: now,
      nextDueDate: nextDueDate,
      isActive: Value(isActive),
      createdAt: now,
    );
  }

  group('RecurringExpenseDao', () {
    test('insertRecurringExpense, getById, and watchAll order by description',
        () async {
      await db.recurringExpenseDao.insertRecurringExpense(
        makeRecurring(
          id: 'r2',
          description: 'Plano de Saúde',
          nextDueDate: DateTime(2025, 2, 10),
        ),
      );
      await db.recurringExpenseDao.insertRecurringExpense(
        makeRecurring(
          id: 'r1',
          description: 'Escola',
          nextDueDate: DateTime(2025, 2, 5),
        ),
      );

      final watched = await db.recurringExpenseDao.watchAll().first;
      expect(watched.map((r) => r.description), ['Escola', 'Plano de Saúde']);

      final found = await db.recurringExpenseDao.getById('r1');
      expect(found?.description, 'Escola');
      expect(await db.recurringExpenseDao.getById('missing'), isNull);
    });

    test('updateRecurringExpense, updateNextDueDate, and setActive mutate row',
        () async {
      await db.recurringExpenseDao.insertRecurringExpense(
        makeRecurring(
          id: 'r1',
          description: 'Escola',
          nextDueDate: DateTime(2025, 2, 5),
        ),
      );
      final existing = (await db.recurringExpenseDao.getById('r1'))!;

      final replaced = await db.recurringExpenseDao.updateRecurringExpense(
        existing.copyWith(amountInCents: 60000).toCompanion(true),
      );
      expect(replaced, isTrue);
      final updated = (await db.recurringExpenseDao.getById('r1'))!;
      expect(updated.amountInCents, 60000);

      final nextDue = DateTime(2025, 3, 5);
      await db.recurringExpenseDao.updateNextDueDate('r1', nextDue);
      expect(
        (await db.recurringExpenseDao.getById('r1'))!.nextDueDate,
        nextDue,
      );

      await db.recurringExpenseDao.setActive('r1', active: false);
      expect((await db.recurringExpenseDao.getById('r1'))!.isActive, isFalse);
    });

    test(
      'watchDue returns only active, non-deleted items with '
      'nextDueDate <= asOf ordered by nextDueDate asc',
      () async {
        final asOf = DateTime(2025, 3, 15);
        await db.recurringExpenseDao.insertRecurringExpense(
          makeRecurring(
            id: 'due-late',
            description: 'Due exact day',
            nextDueDate: DateTime(2025, 3, 15),
          ),
        );
        await db.recurringExpenseDao.insertRecurringExpense(
          makeRecurring(
            id: 'due-early',
            description: 'Due earlier',
            nextDueDate: DateTime(2025, 3),
          ),
        );
        await db.recurringExpenseDao.insertRecurringExpense(
          makeRecurring(
            id: 'future',
            description: 'Future',
            nextDueDate: DateTime(2025, 3, 16),
          ),
        );
        await db.recurringExpenseDao.insertRecurringExpense(
          makeRecurring(
            id: 'inactive',
            description: 'Inactive',
            nextDueDate: DateTime(2025, 2),
            isActive: false,
          ),
        );
        await db.recurringExpenseDao.insertRecurringExpense(
          makeRecurring(
            id: 'deleted',
            description: 'Deleted',
            nextDueDate: DateTime(2025, 2),
          ),
        );
        await db.recurringExpenseDao.softDelete('deleted');

        final due = await db.recurringExpenseDao.watchDue(asOf).first;
        expect(due.map((r) => r.id), ['due-early', 'due-late']);
      },
    );

    test('softDelete hides item from getById and watchAll', () async {
      await db.recurringExpenseDao.insertRecurringExpense(
        makeRecurring(
          id: 'r1',
          description: 'Academia',
          nextDueDate: DateTime(2025, 2, 10),
        ),
      );

      await db.recurringExpenseDao.softDelete('r1');

      expect(await db.recurringExpenseDao.getById('r1'), isNull);
      expect(await db.recurringExpenseDao.watchAll().first, isEmpty);
    });
  });
}
