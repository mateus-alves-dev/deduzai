import 'dart:io';

import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/database/tables/app_settings_table.dart';
import 'package:deduzai/core/storage/receipt_storage_helper.dart';
import 'package:deduzai/features/backup/data/backup_archive_service.dart';
import 'package:deduzai/features/backup/domain/backup_service.dart';
import 'package:deduzai/features/backup/domain/models/backup_manifest.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  late Directory rootTempDir;
  late Directory docsDir;
  late Directory tempDir;
  late ReceiptStorageHelper storageHelper;
  late BackupArchiveService archiveService;
  late BackupService service;

  setUp(() async {
    rootTempDir = await Directory.systemTemp.createTemp('backup_service_test_');
    docsDir = await Directory(p.join(rootTempDir.path, 'docs')).create();
    tempDir = await Directory(p.join(rootTempDir.path, 'temp')).create();

    storageHelper = ReceiptStorageHelper(
      documentsDirectoryProvider: () async => docsDir,
    );
    archiveService = const BackupArchiveService();
    service = BackupService(
      storageHelper: storageHelper,
      archiveService: archiveService,
      tempDirectoryProvider: () async => tempDir,
      appVersionProvider: () async => '0.1.0+1',
      nowProvider: () => DateTime(2026, 12, 4, 22, 15, 30),
    );
  });

  tearDown(() async {
    if (rootTempDir.existsSync()) {
      await rootTempDir.delete(recursive: true);
    }
  });

  Future<AppDatabase> openDiskDb(Directory dir) async {
    final dbFile = File(
      p.join(dir.path, ReceiptStorageHelper.databaseFileName),
    );
    return AppDatabase.forTesting(NativeDatabase(dbFile));
  }

  Future<void> populateAllSevenTables(
    AppDatabase db,
    Directory targetDocsDir,
  ) async {
    final now = DateTime(2026, 6, 15, 10, 30);

    // 1. Expenses: 1 active + 1 soft-deleted
    final activeReceiptFile = File(
      p.join(targetDocsDir.path, 'receipt_1001.jpg'),
    );
    await activeReceiptFile.writeAsBytes([0xFF, 0xD8, 0xFF, 1, 2, 3]);

    final archivedReceiptFile = File(
      p.join(targetDocsDir.path, 'receipt_1002.pdf'),
    );
    await archivedReceiptFile.writeAsString('%PDF-1.4 archived receipt');

    await db.into(db.expenses).insert(
          ExpensesCompanion.insert(
            id: 'exp-active',
            date: now,
            category: 'saude',
            amountInCents: 35000,
            description: 'Consulta médica',
            receiptPath: Value(activeReceiptFile.path),
            beneficiario: const Value('Clínica Saúde'),
            cnpj: const Value('11222333000181'),
            createdAt: now,
          ),
        );
    await db.into(db.expenses).insert(
          ExpensesCompanion.insert(
            id: 'exp-archived',
            date: now,
            category: 'educacao',
            amountInCents: 120000,
            description: 'Curso arquivado',
            receiptPath: Value(archivedReceiptFile.path),
            createdAt: now,
            deletedAt: Value(now),
          ),
        );

    // 2. Receipts (active + soft-deleted expense)
    await db.into(db.receipts).insert(
          ReceiptsCompanion.insert(
            id: 'rec-active',
            expenseId: 'exp-active',
            localPath: activeReceiptFile.path,
            mimeType: const Value('image/jpeg'),
            createdAt: now,
          ),
        );
    await db.into(db.receipts).insert(
          ReceiptsCompanion.insert(
            id: 'rec-archived',
            expenseId: 'exp-archived',
            localPath: archivedReceiptFile.path,
            mimeType: const Value('application/pdf'),
            createdAt: now,
          ),
        );

    // 3. Dependents
    await db.into(db.dependents).insert(
          DependentsCompanion.insert(
            id: 'dep-1',
            name: 'Lucas Silva',
            relationship: 'filho',
            birthDate: DateTime(2018, 3, 20),
            createdAt: now,
          ),
        );

    // 4. Recurring expenses
    await db.into(db.recurringExpenses).insert(
          RecurringExpensesCompanion.insert(
            id: 'rec-exp-1',
            description: 'Plano de Saúde',
            amountInCents: 80000,
            category: 'saude',
            frequency: 'monthly',
            referenceDate: now,
            nextDueDate: DateTime(2026, 7, 15),
            createdAt: now,
          ),
        );

    // 5. Filter favorites
    await db.into(db.filterFavorites).insert(
          FilterFavoritesCompanion.insert(
            id: 'fav-1',
            nome: 'Saúde 2026',
            categorias: const Value('["saude"]'),
            criadoEm: now,
            atualizadoEm: now,
          ),
        );

    // 6. CNPJ preferences
    await db.into(db.cnpjPreferences).insert(
          CnpjPreferencesCompanion.insert(
            cnpj: '11222333000181',
            category: 'saude',
            beneficiario: const Value('Clínica Saúde'),
            updatedAt: now,
          ),
        );

    // 7. App settings
    await db.appSettingsDao.setValue(AppSettingsKeys.themeMode, 'dark');
    await db.appSettingsDao.setValue(
      AppSettingsKeys.reminderFrequency,
      ReminderFrequency.weekly.name,
    );

    // 8. Monthly check-ins
    await db.monthlyCheckinDao.upsertCheckin(
      year: 2026,
      month: 5,
      outcome: 'completed',
      now: now,
    );
  }

  group('BackupService.createBackup', () {
    test('backs up populated DB with all 7 tables and soft-deleted receipts',
        () async {
      final db = await openDiskDb(docsDir);
      addTearDown(db.close);

      await populateAllSevenTables(db, docsDir);

      // Place an older temp backup that should be cleaned before creating new.
      final backupsDir = Directory(
        p.join(tempDir.path, BackupService.backupsTempDirName),
      );
      await backupsDir.create(recursive: true);
      final staleZip = File(p.join(backupsDir.path, 'deduzai_backup_old.zip'));
      await staleZip.writeAsString('stale');

      final result = await service.createBackup(db);

      expect(result.fileName, 'deduzai_backup_20261204_221530.zip');
      expect(File(result.archivePath).existsSync(), isTrue);
      expect(staleZip.existsSync(), isFalse);
      expect(result.missingReceiptsCount, 0);
      expect(result.manifest.formatVersion, kCurrentBackupFormatVersion);
      expect(result.manifest.schemaVersion, db.schemaVersion);
      expect(result.manifest.appVersion, '0.1.0+1');
      expect(result.manifest.counts.expenses, 1);
      expect(result.manifest.counts.archivedExpenses, 1);
      expect(result.manifest.counts.receipts, 2);
      expect(result.manifest.counts.dependents, 1);
      expect(result.manifest.counts.recurringExpenses, 1);

      // Verify archive extracts cleanly and snapshot contains all 7 tables.
      final verifyStaging = p.join(rootTempDir.path, 'verify_populated');
      final staged = await archiveService.extractAndValidateArchive(
        zipPath: result.archivePath,
        stagingDirPath: verifyStaging,
        maxSupportedSchemaVersion: db.schemaVersion,
      );

      final snapshotDb = AppDatabase.forTesting(
        NativeDatabase(File(staged.databaseFilePath)),
      );
      addTearDown(snapshotDb.close);

      expect((await snapshotDb.select(snapshotDb.expenses).get()).length, 2);
      expect((await snapshotDb.select(snapshotDb.receipts).get()).length, 2);
      expect((await snapshotDb.select(snapshotDb.dependents).get()).length, 1);
      expect(
        (await snapshotDb.select(snapshotDb.recurringExpenses).get()).length,
        1,
      );
      expect(
        (await snapshotDb.select(snapshotDb.filterFavorites).get()).length,
        1,
      );
      expect(
        (await snapshotDb.select(snapshotDb.cnpjPreferences).get()).length,
        1,
      );
      expect(
        await snapshotDb.appSettingsDao.getValue(AppSettingsKeys.themeMode),
        'dark',
      );
      final snapshotCheckin =
          await snapshotDb.monthlyCheckinDao.getByMonth(2026, 5);
      expect(snapshotCheckin, isNotNull);
      expect(snapshotCheckin!.outcome, 'completed');
    });

    test('succeeds with empty database', () async {
      final db = await openDiskDb(docsDir);
      addTearDown(db.close);

      final result = await service.createBackup(db);

      expect(File(result.archivePath).existsSync(), isTrue);
      expect(result.missingReceiptsCount, 0);
      expect(result.manifest.counts.expenses, 0);
      expect(result.manifest.counts.archivedExpenses, 0);
      expect(result.manifest.counts.receipts, 0);
      expect(result.manifest.receipts, isEmpty);

      final verifyStaging = p.join(rootTempDir.path, 'verify_empty');
      final staged = await archiveService.extractAndValidateArchive(
        zipPath: result.archivePath,
        stagingDirPath: verifyStaging,
        maxSupportedSchemaVersion: db.schemaVersion,
      );
      expect(staged.preview.expenseCount, 0);
      expect(staged.preview.receiptCount, 0);
    });

    test('skips missing receipt files gracefully and reports missing count',
        () async {
      final db = await openDiskDb(docsDir);
      addTearDown(db.close);

      final now = DateTime(2026, 6, 15);
      final existingFile = File(p.join(docsDir.path, 'receipt_exists.jpg'));
      await existingFile.writeAsBytes([1, 2, 3, 4]);

      await db.into(db.expenses).insert(
            ExpensesCompanion.insert(
              id: 'exp-1',
              date: now,
              category: 'saude',
              amountInCents: 10000,
              description: 'Exame',
              createdAt: now,
            ),
          );
      await db.into(db.receipts).insert(
            ReceiptsCompanion.insert(
              id: 'rec-exists',
              expenseId: 'exp-1',
              localPath: existingFile.path,
              createdAt: now,
            ),
          );
      await db.into(db.receipts).insert(
            ReceiptsCompanion.insert(
              id: 'rec-missing',
              expenseId: 'exp-1',
              localPath: p.join(docsDir.path, 'receipt_deleted_from_disk.jpg'),
              createdAt: now,
            ),
          );

      final result = await service.createBackup(db);

      expect(result.missingReceiptsCount, 1);
      expect(result.manifest.counts.receipts, 1);
      expect(result.manifest.receipts.length, 1);
      expect(result.manifest.receipts.single.receiptId, 'rec-exists');
    });

    test('disambiguates colliding receipt basenames from different directories',
        () async {
      final db = await openDiskDb(docsDir);
      addTearDown(db.close);

      final now = DateTime(2026, 6, 15);
      final dirA = await Directory(p.join(rootTempDir.path, 'dirA')).create();
      final dirB = await Directory(p.join(rootTempDir.path, 'dirB')).create();
      final fileA = File(p.join(dirA.path, 'nota.pdf'));
      final fileB = File(p.join(dirB.path, 'nota.pdf'));
      await fileA.writeAsString('content A');
      await fileB.writeAsString('content B');

      await db.into(db.expenses).insert(
            ExpensesCompanion.insert(
              id: 'exp-col',
              date: now,
              category: 'saude',
              amountInCents: 20000,
              description: 'Colisão',
              createdAt: now,
            ),
          );
      await db.into(db.receipts).insert(
            ReceiptsCompanion.insert(
              id: 'rec-a',
              expenseId: 'exp-col',
              localPath: fileA.path,
              createdAt: now,
            ),
          );
      await db.into(db.receipts).insert(
            ReceiptsCompanion.insert(
              id: 'rec-b',
              expenseId: 'exp-col',
              localPath: fileB.path,
              createdAt: now,
            ),
          );

      final result = await service.createBackup(db);
      expect(result.manifest.receipts.length, 2);
      final fileNames =
          result.manifest.receipts.map((r) => r.fileName).toList();
      expect(fileNames.toSet().length, 2);
      expect(fileNames, contains('nota.pdf'));
      expect(fileNames, contains('rec-b_nota.pdf'));
    });
  });

  group('BackupService.inspectBackup & restoreBackup', () {
    test(
      'round-trips into a different documents directory, rewrites receipt '
      'paths, and removes orphaned receipts while preserving unrelated files',
      () async {
        // 1. Create backup on Device A (docsDir).
        final sourceDb = await openDiskDb(docsDir);
        addTearDown(sourceDb.close);
        await populateAllSevenTables(sourceDb, docsDir);
        final backupResult = await service.createBackup(sourceDb);

        // 2. Prepare Device B (a completely different documents directory) with
        //    stale data, stale SQLite sidecars, orphaned receipts, and an
        //    unrelated user document.
        final targetDocsDir = await Directory(
          p.join(rootTempDir.path, 'device_b_docs'),
        ).create();
        final targetTempDir = await Directory(
          p.join(rootTempDir.path, 'device_b_temp'),
        ).create();

        final targetService = BackupService(
          storageHelper: ReceiptStorageHelper(
            documentsDirectoryProvider: () async => targetDocsDir,
          ),
          archiveService: archiveService,
          tempDirectoryProvider: () async => targetTempDir,
          appVersionProvider: () async => '0.1.0+1',
          nowProvider: () => DateTime(2026, 12, 5, 9),
        );

        final targetDbBefore = await openDiskDb(targetDocsDir);
        final now = DateTime(2026, 1, 10);
        final orphanDbReceipt = File(
          p.join(targetDocsDir.path, 'old_custom_doc.png'),
        );
        await orphanDbReceipt.writeAsBytes([5, 5, 5]);
        final orphanUnreferencedReceipt = File(
          p.join(targetDocsDir.path, 'receipt_orphan_999.jpg'),
        );
        await orphanUnreferencedReceipt.writeAsBytes([6, 6, 6]);
        final unrelatedDoc = File(
          p.join(targetDocsDir.path, 'unrelated_user_file.txt'),
        );
        await unrelatedDoc.writeAsString('do not delete me');

        await targetDbBefore.into(targetDbBefore.expenses).insert(
              ExpensesCompanion.insert(
                id: 'exp-old-device-b',
                date: now,
                category: 'saude',
                amountInCents: 9999,
                description: 'Old expense',
                createdAt: now,
              ),
            );
        await targetDbBefore.into(targetDbBefore.receipts).insert(
              ReceiptsCompanion.insert(
                id: 'rec-old-device-b',
                expenseId: 'exp-old-device-b',
                localPath: orphanDbReceipt.path,
                createdAt: now,
              ),
            );

        // Create fake stale SQLite sidecar files to ensure removal during swap.
        final staleWal = File(p.join(targetDocsDir.path, 'deduzai.db-wal'));
        final staleShm = File(p.join(targetDocsDir.path, 'deduzai.db-shm'));
        await staleWal.writeAsString('stale wal');
        await staleShm.writeAsString('stale shm');

        // 3. Inspect and restore into Device B.
        final staged = await targetService.inspectBackup(
          zipPath: backupResult.archivePath,
          maxSupportedSchemaVersion: targetDbBefore.schemaVersion,
        );
        expect(staged.preview.expenseCount, 1);
        expect(staged.preview.archivedExpenseCount, 1);
        expect(staged.preview.receiptCount, 2);

        AppDatabase? restoredDb;
        await targetService.restoreBackup(
          staged: staged,
          currentDb: targetDbBefore,
          reopenDatabase: () async {
            restoredDb = await openDiskDb(targetDocsDir);
            return restoredDb!;
          },
        );
        addTearDown(() async => restoredDb?.close());

        // 4. Verify all 7 tables restored, old data gone.
        final expenses = await restoredDb!.select(restoredDb!.expenses).get();
        expect(expenses.map((e) => e.id).toSet(), {
          'exp-active',
          'exp-archived',
        });

        final receipts = await restoredDb!.select(restoredDb!.receipts).get();
        expect(receipts.length, 2);
        for (final r in receipts) {
          expect(p.dirname(r.localPath), targetDocsDir.path);
          expect(File(r.localPath).existsSync(), isTrue);
        }

        // Verify legacy expenses.receiptPath also rewritten to targetDocsDir.
        for (final e in expenses) {
          expect(e.receiptPath, isNotNull);
          expect(p.dirname(e.receiptPath!), targetDocsDir.path);
          expect(File(e.receiptPath!).existsSync(), isTrue);
        }

        expect(
          (await restoredDb!.select(restoredDb!.dependents).get()).length,
          1,
        );
        expect(
          (await restoredDb!.select(restoredDb!.recurringExpenses).get())
              .length,
          1,
        );
        expect(
          (await restoredDb!.select(restoredDb!.filterFavorites).get()).length,
          1,
        );
        expect(
          (await restoredDb!.select(restoredDb!.cnpjPreferences).get()).length,
          1,
        );
        expect(
          await restoredDb!.appSettingsDao.getValue(AppSettingsKeys.themeMode),
          'dark',
        );
        final restoredCheckin =
            await restoredDb!.monthlyCheckinDao.getByMonth(2026, 5);
        expect(restoredCheckin, isNotNull);
        expect(restoredCheckin!.outcome, 'completed');

        // 5. Verify orphaned receipts removed, unrelated file preserved,
        //    and temp staging/rollback directories cleaned up.
        expect(orphanDbReceipt.existsSync(), isFalse);
        expect(orphanUnreferencedReceipt.existsSync(), isFalse);
        expect(unrelatedDoc.existsSync(), isTrue);
        expect(Directory(staged.stagingDirPath).existsSync(), isFalse);
      },
    );

    test('discardStagedBackup cleans up staging directory on cancel', () async {
      final db = await openDiskDb(docsDir);
      addTearDown(db.close);
      final backupResult = await service.createBackup(db);

      final staged = await service.inspectBackup(
        zipPath: backupResult.archivePath,
        maxSupportedSchemaVersion: db.schemaVersion,
      );
      expect(Directory(staged.stagingDirPath).existsSync(), isTrue);

      await service.discardStagedBackup(staged);
      expect(Directory(staged.stagingDirPath).existsSync(), isFalse);
    });

    test('restores older compatible schema (v10) and runs forward migration',
        () async {
      // Build a real SQLite v10 database (no `dependents` table,
      // user_version = 10) using AppDatabase, then drop `dependents` and
      // downgrade user_version to 10.
      final legacyDbFile = File(p.join(rootTempDir.path, 'legacy_v10.db'));
      final seedDb = AppDatabase.forTesting(NativeDatabase(legacyDbFile));
      final now = DateTime(2025, 11, 20);
      await seedDb.into(seedDb.expenses).insert(
            ExpensesCompanion.insert(
              id: 'exp-v10',
              date: now,
              category: 'saude',
              amountInCents: 42000,
              description: 'Gasto v10',
              receiptPath: const Value('/old/path/receipt_v10.jpg'),
              createdAt: now,
            ),
          );
      await seedDb.into(seedDb.receipts).insert(
            ReceiptsCompanion.insert(
              id: 'rec-v10',
              expenseId: 'exp-v10',
              localPath: '/old/path/receipt_v10.jpg',
              createdAt: now,
            ),
          );
      await seedDb.customStatement('DROP TABLE dependents');
      await seedDb.customStatement('PRAGMA user_version = 10');
      final currentSchemaVersion = seedDb.schemaVersion;
      await seedDb.close();

      // Package v10 DB + receipt into a valid backup archive.
      final legacyReceipt = File(p.join(rootTempDir.path, 'receipt_v10.jpg'));
      await legacyReceipt.writeAsBytes([0xFF, 0xD8, 0xFF, 0xAA]);
      final dbSha = await archiveService.computeFileSha256(legacyDbFile);
      final recSha = await archiveService.computeFileSha256(legacyReceipt);

      final manifest = BackupManifest(
        formatVersion: kCurrentBackupFormatVersion,
        appVersion: '0.0.9+1',
        schemaVersion: 10,
        createdAt: DateTime.utc(2025, 11, 20, 12),
        counts: const BackupCounts(
          expenses: 1,
          archivedExpenses: 0,
          receipts: 1,
          dependents: 0,
          recurringExpenses: 0,
        ),
        database: BackupFileEntry(
          entry: BackupArchiveService.databaseEntryName,
          sizeBytes: await legacyDbFile.length(),
          sha256: dbSha,
        ),
        receipts: [
          BackupReceiptEntry(
            receiptId: 'rec-v10',
            entry: 'receipts/receipt_v10.jpg',
            fileName: 'receipt_v10.jpg',
            sizeBytes: await legacyReceipt.length(),
            sha256: recSha,
          ),
        ],
      );

      final zipPath = p.join(rootTempDir.path, 'backup_v10.zip');
      await archiveService.createArchive(
        outputZipPath: zipPath,
        databaseFile: legacyDbFile,
        manifest: manifest,
        receiptEntries: {'receipts/receipt_v10.jpg': legacyReceipt},
      );

      // Inspect & restore into current docsDir.
      final currentDb = await openDiskDb(docsDir);
      final staged = await service.inspectBackup(
        zipPath: zipPath,
        maxSupportedSchemaVersion: currentSchemaVersion,
      );
      expect(staged.manifest.schemaVersion, 10);

      AppDatabase? migratedDb;
      await service.restoreBackup(
        staged: staged,
        currentDb: currentDb,
        reopenDatabase: () async {
          migratedDb = await openDiskDb(docsDir);
          return migratedDb!;
        },
      );
      addTearDown(() async => migratedDb?.close());

      // Forward migration must have created `dependents` table and upgraded
      // user_version while keeping v10 expense & rewriting receipt path.
      final expenses = await migratedDb!.select(migratedDb!.expenses).get();
      expect(expenses.single.id, 'exp-v10');

      final dependents = await migratedDb!.select(migratedDb!.dependents).get();
      expect(dependents, isEmpty);

      final receipts = await migratedDb!.select(migratedDb!.receipts).get();
      expect(
        receipts.single.localPath,
        p.join(docsDir.path, 'receipt_v10.jpg'),
      );
      expect(File(receipts.single.localPath).existsSync(), isTrue);
    });

    test(
      'automatically rolls back pre-restore DB and receipts on swap/reopen '
      'failure',
      () async {
        // 1. Create a valid backup from Device A containing receipt_1001.jpg
        //    and receipt_1002.pdf.
        final sourceDocs = await Directory(
          p.join(rootTempDir.path, 'source_docs_rb'),
        ).create();
        final sourceService = BackupService(
          storageHelper: ReceiptStorageHelper(
            documentsDirectoryProvider: () async => sourceDocs,
          ),
          archiveService: archiveService,
          tempDirectoryProvider: () async => tempDir,
          appVersionProvider: () async => '0.1.0+1',
          nowProvider: () => DateTime(2026, 12, 4, 22, 15, 30),
        );
        final sourceDb = await openDiskDb(sourceDocs);
        addTearDown(sourceDb.close);
        await populateAllSevenTables(sourceDb, sourceDocs);
        final backupResult = await sourceService.createBackup(sourceDb);

        // 2. Seed current docsDir with pre-restore DB + an overwritten receipt
        //    (same filename `receipt_1001.jpg` with different bytes) + a unique
        //    pre-restore receipt `receipt_pre_only.png`.
        final currentDb = await openDiskDb(docsDir);
        final now = DateTime(2026, 2);
        final preOverwrittenReceipt = File(
          p.join(docsDir.path, 'receipt_1001.jpg'),
        );
        await preOverwrittenReceipt.writeAsBytes([9, 9, 9, 9]);
        final preUniqueReceipt = File(
          p.join(docsDir.path, 'receipt_pre_only.png'),
        );
        await preUniqueReceipt.writeAsBytes([7, 7, 7]);

        await currentDb.into(currentDb.expenses).insert(
              ExpensesCompanion.insert(
                id: 'exp-pre-restore',
                date: now,
                category: 'educacao',
                amountInCents: 77700,
                description: 'Pre-restore expense',
                createdAt: now,
              ),
            );
        await currentDb.into(currentDb.receipts).insert(
              ReceiptsCompanion.insert(
                id: 'rec-pre-1',
                expenseId: 'exp-pre-restore',
                localPath: preOverwrittenReceipt.path,
                createdAt: now,
              ),
            );
        await currentDb.into(currentDb.receipts).insert(
              ReceiptsCompanion.insert(
                id: 'rec-pre-2',
                expenseId: 'exp-pre-restore',
                localPath: preUniqueReceipt.path,
                createdAt: now,
              ),
            );

        // 3. Stage backup and force failure during Phase 4 reopen (after Phase
        //    3 has already swapped deduzai.db and receipts!).
        final staged = await service.inspectBackup(
          zipPath: backupResult.archivePath,
          maxSupportedSchemaVersion: currentDb.schemaVersion,
        );

        var rollbackReopenCalled = false;
        await expectLater(
          service.restoreBackup(
            staged: staged,
            currentDb: currentDb,
            reopenDatabase: () async =>
                throw const FileSystemException('Simulated reopen failure'),
            onRollbackReopen: () async {
              rollbackReopenCalled = true;
            },
          ),
          throwsA(
            isA<BackupRestoreException>()
                .having((e) => e.rolledBack, 'rolledBack', isTrue)
                .having(
                  (e) => e.userMessage,
                  'userMessage',
                  contains('Seus dados anteriores foram preservados'),
                ),
          ),
        );

        expect(rollbackReopenCalled, isTrue);

        // 4. Reopen docsDir DB and verify pre-restore data & receipts intact.
        final verifiedDb = await openDiskDb(docsDir);
        addTearDown(verifiedDb.close);

        final expenses = await verifiedDb.select(verifiedDb.expenses).get();
        expect(expenses.map((e) => e.id).toList(), ['exp-pre-restore']);

        // Overwritten receipt must have its pre-restore bytes restored.
        expect(await preOverwrittenReceipt.readAsBytes(), [9, 9, 9, 9]);
        // Pre-restore unique receipt must still exist.
        expect(await preUniqueReceipt.readAsBytes(), [7, 7, 7]);
        // Newly copied incoming receipt must have been removed by rollback.
        expect(
          File(p.join(docsDir.path, 'receipt_1002.pdf')).existsSync(),
          isFalse,
        );
        // Staging directory must be cleaned up.
        expect(Directory(staged.stagingDirPath).existsSync(), isFalse);
      },
    );
  });
}
