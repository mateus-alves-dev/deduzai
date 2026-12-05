import 'package:deduzai/core/database/app_database.dart';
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

  Future<void> insertExpense(String id) {
    final now = DateTime(2025, 5, 10);
    return db.expenseDao.insertExpense(
      ExpensesCompanion.insert(
        id: id,
        date: now,
        category: 'saude',
        amountInCents: 15000,
        description: 'Consulta $id',
        createdAt: now,
      ),
    );
  }

  test(
    'watchReceiptPathsByExpenseId groups paths and emits reactively on insert',
    () async {
      await insertExpense('exp-1');
      await insertExpense('exp-2');

      final emissions = <Map<String, List<String>>>[];
      final sub = db.receiptDao.watchReceiptPathsByExpenseId().listen(
        emissions.add,
      );
      addTearDown(sub.cancel);

      // Wait for initial empty map emission.
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(emissions, isNotEmpty);
      expect(emissions.last, isEmpty);

      // Insert first receipt for exp-1.
      await db.receiptDao.insertReceipt(
        ReceiptsCompanion.insert(
          id: 'rec-1',
          expenseId: 'exp-1',
          localPath: '/docs/r1.jpg',
          createdAt: DateTime(2025, 5, 10),
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(emissions.last, {
        'exp-1': ['/docs/r1.jpg'],
      });

      // Insert second receipt for exp-1 and first receipt for exp-2.
      await db.receiptDao.insertReceipt(
        ReceiptsCompanion.insert(
          id: 'rec-2',
          expenseId: 'exp-1',
          localPath: '/docs/r2.jpg',
          createdAt: DateTime(2025, 5, 11),
        ),
      );
      await db.receiptDao.insertReceipt(
        ReceiptsCompanion.insert(
          id: 'rec-3',
          expenseId: 'exp-2',
          localPath: '/docs/r3.jpg',
          createdAt: DateTime(2025, 5, 12),
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(
        emissions.last['exp-1'],
        containsAll(['/docs/r1.jpg', '/docs/r2.jpg']),
      );
      expect(emissions.last['exp-1'], hasLength(2));
      expect(emissions.last['exp-2'], ['/docs/r3.jpg']);
    },
  );
}
