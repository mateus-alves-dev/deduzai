import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/domain/models/category.dart';
import 'package:deduzai/features/expense_entry/domain/expense_service.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late ExpenseService service;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    service = ExpenseService(db.expenseDao, db.receiptDao);
  });

  tearDown(() async {
    await db.close();
  });

  group('ExpenseService dependent linking', () {
    test('createExpense defaults dependentId to null (Titular)', () async {
      await service.createExpense(
        date: DateTime(2025, 5, 10),
        category: DeductionCategory.saude,
        amountInCents: 25000,
        description: 'Consulta',
      );

      final expenses = await db.expenseDao.getAll();
      expect(expenses, hasLength(1));
      expect(expenses.single.dependentId, isNull);
    });

    test('createExpense persists explicit dependentId', () async {
      await service.createExpense(
        date: DateTime(2025, 5, 10),
        category: DeductionCategory.educacao,
        amountInCents: 120000,
        description: 'Mensalidade escolar',
        dependentId: 'dep-1',
      );

      final expenses = await db.expenseDao.getAll();
      expect(expenses, hasLength(1));
      expect(expenses.single.dependentId, 'dep-1');
    });

    test(
      'updateExpense reassigns attribution between Titular and dependents',
      () async {
        await service.createExpense(
          date: DateTime(2025, 5, 10),
          category: DeductionCategory.educacao,
          amountInCents: 80000,
          description: 'Escola',
        );

        final initial = (await db.expenseDao.getAll()).single;
        expect(initial.dependentId, isNull);

        // Titular -> dep-1
        await service.updateExpense(
          existing: initial,
          date: initial.date,
          category: DeductionCategory.educacao,
          amountInCents: initial.amountInCents,
          description: initial.description,
          dependentId: 'dep-1',
        );
        final linkedToDep1 = (await db.expenseDao.getAll()).single;
        expect(linkedToDep1.dependentId, 'dep-1');

        // dep-1 -> dep-2
        await service.updateExpense(
          existing: linkedToDep1,
          date: linkedToDep1.date,
          category: DeductionCategory.educacao,
          amountInCents: linkedToDep1.amountInCents,
          description: linkedToDep1.description,
          dependentId: 'dep-2',
        );
        final linkedToDep2 = (await db.expenseDao.getAll()).single;
        expect(linkedToDep2.dependentId, 'dep-2');

        // dep-2 -> Titular (null)
        await service.updateExpense(
          existing: linkedToDep2,
          date: linkedToDep2.date,
          category: DeductionCategory.educacao,
          amountInCents: linkedToDep2.amountInCents,
          description: linkedToDep2.description,
        );
        final cleared = (await db.expenseDao.getAll()).single;
        expect(cleared.dependentId, isNull);
      },
    );
  });
}
