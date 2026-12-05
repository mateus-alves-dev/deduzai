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

  Future<void> seedExpense(String id) async {
    final now = DateTime(2025, 6, 15);
    await db.expenseDao.insertExpense(
      ExpensesCompanion.insert(
        id: id,
        date: now,
        category: 'saude',
        amountInCents: 15000,
        description: 'Despesa $id',
        createdAt: now,
      ),
    );
  }

  ReceiptsCompanion makeReceipt({
    required String id,
    required String expenseId,
    String localPath = '/tmp/receipt.jpg',
    DateTime? createdAt,
    String? mimeType = 'image/jpeg',
    int? tamanhoBytes = 1024,
    String? ocrStatus = 'done',
  }) {
    return ReceiptsCompanion.insert(
      id: id,
      expenseId: expenseId,
      localPath: localPath,
      mimeType: Value(mimeType),
      tamanhoBytes: Value(tamanhoBytes),
      ocrStatus: Value(ocrStatus),
      createdAt: createdAt ?? DateTime(2025, 6, 15),
    );
  }

  group('ReceiptDao', () {
    test('insertReceipt and findById return stored receipt or null', () async {
      await seedExpense('e1');
      await db.receiptDao.insertReceipt(
        makeReceipt(
          id: 'r1',
          expenseId: 'e1',
          localPath: '/docs/r1.jpg',
          tamanhoBytes: 2048,
          ocrStatus: 'completed',
        ),
      );

      final found = await db.receiptDao.findById('r1');
      expect(found, isNotNull);
      expect(found!.expenseId, 'e1');
      expect(found.localPath, '/docs/r1.jpg');
      expect(found.mimeType, 'image/jpeg');
      expect(found.tamanhoBytes, 2048);
      expect(found.ocrStatus, 'completed');

      expect(await db.receiptDao.findById('missing'), isNull);
    });

    test('watchByExpenseId streams only receipts for given expense', () async {
      await seedExpense('e1');
      await seedExpense('e2');

      await db.receiptDao.insertReceipt(makeReceipt(id: 'r2', expenseId: 'e2'));
      expect(await db.receiptDao.watchByExpenseId('e1').first, isEmpty);

      final stream = db.receiptDao.watchByExpenseId('e1');
      final emissionsFuture = stream.take(2).toList();

      await Future<void>.delayed(Duration.zero);
      await db.receiptDao.insertReceipt(makeReceipt(id: 'r1', expenseId: 'e1'));

      final emissions = await emissionsFuture;
      expect(emissions[0], isEmpty);
      expect(emissions[1].map((r) => r.id), ['r1']);
    });

    test('getExpenseIdsWithReceipts handles empty and populated lists',
        () async {
      expect(await db.receiptDao.getExpenseIdsWithReceipts([]), isEmpty);

      await seedExpense('e1');
      await seedExpense('e2');
      await seedExpense('e3');
      await db.receiptDao.insertReceipt(makeReceipt(id: 'r1', expenseId: 'e1'));
      await db.receiptDao.insertReceipt(makeReceipt(id: 'r2', expenseId: 'e1'));
      await db.receiptDao.insertReceipt(makeReceipt(id: 'r3', expenseId: 'e3'));

      final withReceipts = await db.receiptDao.getExpenseIdsWithReceipts([
        'e1',
        'e2',
        'e3',
      ]);
      expect(withReceipts, {'e1', 'e3'});
    });

    test('watchAllExpenseIdsWithReceipts emits distinct expense IDs', () async {
      await seedExpense('e1');
      await seedExpense('e2');

      await db.receiptDao.insertReceipt(makeReceipt(id: 'r1', expenseId: 'e1'));
      await db.receiptDao.insertReceipt(makeReceipt(id: 'r2', expenseId: 'e1'));
      await db.receiptDao.insertReceipt(makeReceipt(id: 'r3', expenseId: 'e2'));

      final ids = await db.receiptDao.watchAllExpenseIdsWithReceipts().first;
      expect(ids, {'e1', 'e2'});
    });

    test(
      'watchArchivedReceiptsWithExpense joins only soft-deleted expenses '
      'ordered by createdAt desc',
      () async {
        await seedExpense('active');
        await seedExpense('deleted-1');
        await seedExpense('deleted-2');

        await db.receiptDao.insertReceipt(
          makeReceipt(
            id: 'r-active',
            expenseId: 'active',
            createdAt: DateTime(2025, 6, 30),
          ),
        );
        await db.receiptDao.insertReceipt(
          makeReceipt(
            id: 'r-old',
            expenseId: 'deleted-1',
            createdAt: DateTime(2025, 6, 10),
          ),
        );
        await db.receiptDao.insertReceipt(
          makeReceipt(
            id: 'r-new',
            expenseId: 'deleted-2',
            createdAt: DateTime(2025, 6, 20),
          ),
        );

        await db.expenseDao.softDelete('deleted-1');
        await db.expenseDao.softDelete('deleted-2');

        final archived =
            await db.receiptDao.watchArchivedReceiptsWithExpense().first;

        expect(archived, hasLength(2));
        expect(archived[0].receipt.id, 'r-new');
        expect(archived[0].expense.id, 'deleted-2');
        expect(archived[0].expense.deletedAt, isNotNull);
        expect(archived[1].receipt.id, 'r-old');
        expect(archived[1].expense.id, 'deleted-1');
      },
    );
  });
}
