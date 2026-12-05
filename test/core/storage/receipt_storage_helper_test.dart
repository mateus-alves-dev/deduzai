import 'dart:io';

import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/storage/receipt_storage_helper.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory tempDir;
  late ReceiptStorageHelper helper;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('receipt_storage_test_');
    helper = ReceiptStorageHelper(
      documentsDirectoryProvider: () async => tempDir,
    );
  });

  tearDown(() async {
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('path resolution & enumeration', () {
    test('resolves database file and SQLite sidecar paths', () async {
      final docsDir = await helper.getDocumentsDirectory();
      expect(docsDir.path, tempDir.path);

      expect(
        helper.databaseFile(docsDir.path).path,
        p.join(docsDir.path, 'deduzai.db'),
      );

      final sidecars = helper
          .databaseSidecarFiles(docsDir.path)
          .map((f) => p.basename(f.path))
          .toList();
      expect(sidecars, [
        'deduzai.db-wal',
        'deduzai.db-shm',
        'deduzai.db-journal',
      ]);

      final all = helper
          .allDatabaseFiles(docsDir.path)
          .map((f) => p.basename(f.path))
          .toList();
      expect(all, [
        'deduzai.db',
        'deduzai.db-wal',
        'deduzai.db-shm',
        'deduzai.db-journal',
      ]);
    });

    test(
      'extracts basename across POSIX, Windows, and arbitrary extensions',
      () {
      expect(
        helper.extractBasename(
          '/var/mobile/Containers/Data/Application/UUID-1/Documents/receipt_1.jpg',
        ),
        'receipt_1.jpg',
      );
      expect(
        helper.extractBasename(r'C:\Users\alice\Documents\nota_fiscal.pdf'),
        'nota_fiscal.pdf',
      );
      expect(
        helper.extractBasename('/data/user/0/app/app_flutter/receipt_2.png'),
        'receipt_2.png',
      );
      expect(helper.extractBasename('   '), '');
    });

    test(
      'collects existing receipt files while ignoring DB and unrelated files',
      () async {
      await File(p.join(tempDir.path, 'deduzai.db')).writeAsString('db');
      await File(p.join(tempDir.path, 'deduzai.db-wal')).writeAsString('wal');
      await File(p.join(tempDir.path, 'receipt_100.jpg')).writeAsString('jpg');
      await File(p.join(tempDir.path, 'receipt_200.pdf')).writeAsString('pdf');
      await File(p.join(tempDir.path, 'custom_doc.png')).writeAsString('png');
      await File(p.join(tempDir.path, 'unrelated.txt')).writeAsString('txt');

      final found = await helper.collectExistingReceiptFileNames(
        documentsDirPath: tempDir.path,
        dbReferencedFileNames: {'custom_doc.png'},
      );

      expect(found, {'receipt_100.jpg', 'receipt_200.pdf', 'custom_doc.png'});
    });
  });

  group('rewriteReceiptPaths', () {
    late AppDatabase db;

    setUp(() {
      db = AppDatabase.forTesting(NativeDatabase.memory());
    });

    tearDown(() async {
      await db.close();
    });

    test(
      'rewrites receipts.local_path and expenses.receipt_path '
      'for any extension',
      () async {
      final now = DateTime(2026, 6, 15);
      await db.into(db.expenses).insert(
            ExpensesCompanion.insert(
              id: 'exp-1',
              date: now,
              category: 'saude',
              amountInCents: 15000,
              description: 'Consulta',
              receiptPath: const Value(
                '/var/mobile/OLD-UUID/Documents/receipt_1.jpg',
              ),
              createdAt: now,
            ),
          );
      await db.into(db.expenses).insert(
            ExpensesCompanion.insert(
              id: 'exp-2',
              date: now,
              category: 'educacao',
              amountInCents: 25000,
              description: 'Mensalidade PDF',
              receiptPath: const Value(
                '/data/user/0/old.device/app_flutter/boleto_escola.pdf',
              ),
              createdAt: now,
            ),
          );
      await db.into(db.expenses).insert(
            ExpensesCompanion.insert(
              id: 'exp-3',
              date: now,
              category: 'saude',
              amountInCents: 5000,
              description: 'Sem comprovante',
              createdAt: now,
            ),
          );

      await db.into(db.receipts).insert(
            ReceiptsCompanion.insert(
              id: 'rec-1',
              expenseId: 'exp-1',
              localPath: '/var/mobile/OLD-UUID/Documents/receipt_1.jpg',
              createdAt: now,
            ),
          );
      await db.into(db.receipts).insert(
            ReceiptsCompanion.insert(
              id: 'rec-2',
              expenseId: 'exp-2',
              localPath: '/data/user/0/old.device/app_flutter/boleto_escola.pdf',
              createdAt: now,
            ),
          );
      await db.into(db.receipts).insert(
            ReceiptsCompanion.insert(
              id: 'rec-3',
              expenseId: 'exp-2',
              localPath: '/old/dir/comprovante.webp',
              createdAt: now,
            ),
          );

      final newDocsDir = p.join(tempDir.path, 'new_device_docs');
      await helper.rewriteReceiptPaths(
        db: db,
        documentsDirPath: newDocsDir,
        receiptIdToFileName: {
          'rec-1': 'receipt_1.jpg',
          'rec-2': 'rec-2_boleto_escola.pdf',
        },
      );

      final updatedReceipts = await db.select(db.receipts).get();
      final byId = {for (final r in updatedReceipts) r.id: r.localPath};
      expect(byId['rec-1'], p.join(newDocsDir, 'receipt_1.jpg'));
      expect(byId['rec-2'], p.join(newDocsDir, 'rec-2_boleto_escola.pdf'));
      expect(byId['rec-3'], p.join(newDocsDir, 'comprovante.webp'));

      final updatedExpenses = await db.select(db.expenses).get();
      final expById = {for (final e in updatedExpenses) e.id: e.receiptPath};
      expect(expById['exp-1'], p.join(newDocsDir, 'receipt_1.jpg'));
      expect(expById['exp-2'], p.join(newDocsDir, 'rec-2_boleto_escola.pdf'));
      expect(expById['exp-3'], isNull);

      final referenced = await helper.getReferencedReceiptFileNames(db);
      expect(referenced, {
        'receipt_1.jpg',
        'rec-2_boleto_escola.pdf',
        'comprovante.webp',
      });
    });
  });
}
