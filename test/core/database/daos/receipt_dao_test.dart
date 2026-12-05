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

    test('batch receipt lookup groups requested rows in order', () async {
      expect(await db.receiptDao.getReceiptsByExpenseIds([]), isEmpty);
      for (final id in ['e1', 'e2', 'unrequested']) {
        await seedExpense(id);
      }
      for (final (id, expenseId, day) in [
        ('later', 'e1', 20),
        ('same-date-b', 'e1', 15),
        ('same-date-a', 'e1', 15),
        ('other', 'e2', 21),
        ('excluded', 'unrequested', 22),
      ]) {
        await db.receiptDao.insertReceipt(
          makeReceipt(
            id: id,
            expenseId: expenseId,
            createdAt: DateTime(2025, 6, day),
          ),
        );
      }

      final receipts = await db.receiptDao.getReceiptsByExpenseIds([
        'e1',
        'e2',
        'missing',
      ]);

      final idsByExpense = receipts.map(
        (expenseId, rows) => MapEntry(expenseId, rows.map((r) => r.id)),
      );
      expect(idsByExpense, {
        'e1': ['same-date-a', 'same-date-b', 'later'],
        'e2': ['other'],
      });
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

    test(
      'watchReceiptPathsByExpenseId groups paths and emits reactively on insert',
      () async {
        await seedExpense('exp-1');
        await seedExpense('exp-2');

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
          makeReceipt(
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
          makeReceipt(
            id: 'rec-2',
            expenseId: 'exp-1',
            localPath: '/docs/r2.jpg',
            createdAt: DateTime(2025, 5, 11),
          ),
        );
        await db.receiptDao.insertReceipt(
          makeReceipt(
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
  });
}
