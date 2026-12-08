import 'dart:io';

import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/database/tables/accountant_link_state_table.dart';
import 'package:deduzai/core/database/tables/app_settings_table.dart';
import 'package:deduzai/core/database/tables/expense_reviews_table.dart';
import 'package:deduzai/core/domain/models/fiscal_year_tax_config.dart';
import 'package:deduzai/core/storage/receipt_storage_helper.dart';
import 'package:deduzai/features/backup/domain/backup_service.dart';
import 'package:deduzai/features/notifications/data/notification_service.dart';
import 'package:deduzai/features/settings/domain/local_data_erasure_service.dart';
import 'package:drift/drift.dart' hide isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:path/path.dart' as p;

class _MockNotificationService extends Mock implements NotificationService {}

void main() {
  late AppDatabase db;
  late _MockNotificationService notificationService;
  late Directory docsDir;
  late Directory tempDir;
  late LocalDataErasureService service;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    notificationService = _MockNotificationService();
    when(() => notificationService.cancelMonthlyReminder())
        .thenAnswer((_) async {});
    when(() => notificationService.cancelIrSeasonReminder())
        .thenAnswer((_) async {});
    when(() => notificationService.cancelPriorMonthFollowup())
        .thenAnswer((_) async {});

    docsDir = await Directory.systemTemp.createTemp('deduzai_erase_docs_');
    tempDir = await Directory.systemTemp.createTemp('deduzai_erase_temp_');

    service = LocalDataErasureService(
      database: db,
      notificationService: notificationService,
      storageHelper: ReceiptStorageHelper(
        documentsDirectoryProvider: () async => docsDir,
      ),
      tempDirectoryProvider: () async => tempDir,
    );
  });

  tearDown(() async {
    await db.close();
    if (docsDir.existsSync()) {
      await docsDir.delete(recursive: true);
    }
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  test(
    'erases all user tables, cancels notifications, removes stored receipts '
    'and staging files, and preserves database files and tax config',
    () async {
      final now = DateTime(2026, 5, 10, 14, 30);

      // Seed files in docsDir: referenced image, referenced PDF, orphaned
      // receipt, database file, and unrelated file.
      final imageReceiptFile = File(p.join(docsDir.path, 'receipt_img_1.jpg'))
        ..writeAsBytesSync([1, 2, 3]);
      final pdfReceiptFile = File(p.join(docsDir.path, 'custom_invoice.pdf'))
        ..writeAsBytesSync([4, 5, 6]);
      final orphanReceiptFile = File(p.join(docsDir.path, 'receipt_orphan.png'))
        ..writeAsBytesSync([7, 8, 9]);
      final dbPlaceholderFile = File(
        p.join(docsDir.path, ReceiptStorageHelper.databaseFileName),
      )..writeAsBytesSync([10, 11]);
      final unrelatedFile = File(p.join(docsDir.path, 'notes.txt'))
        ..writeAsStringSync('keep');

      // Seed residual staging files in tempDir.
      final sharedIntakeDir = Directory(
        p.join(tempDir.path, LocalDataErasureService.sharedIntakeTempDirName),
      )..createSync(recursive: true);
      final stagedShareFile = File(p.join(sharedIntakeDir.path, 'intake.pdf'))
        ..writeAsBytesSync([12, 13]);

      final tempBackupsDir = Directory(
        p.join(tempDir.path, BackupService.backupsTempDirName),
      )..createSync(recursive: true);
      final stagedBackupFile = File(
        p.join(tempBackupsDir.path, 'deduzai_backup_20260510.zip'),
      )..writeAsBytesSync([14, 15]);

      // Populate every user table in AppDatabase.
      await db.into(db.dependents).insert(
        DependentsCompanion.insert(
          id: 'dep-1',
          name: 'Maria Silva',
          relationship: 'FILHO',
          birthDate: DateTime(2018, 3, 20),
          createdAt: now,
        ),
      );
      await db.into(db.expenses).insert(
        ExpensesCompanion.insert(
          id: 'exp-1',
          date: now,
          category: 'saude',
          amountInCents: 35000,
          description: 'Consulta médica',
          receiptPath: Value(imageReceiptFile.path),
          beneficiario: const Value('Clínica Saúde'),
          cnpj: const Value('12345678000199'),
          dependentId: const Value('dep-1'),
          createdAt: now,
        ),
      );
      await db.into(db.receipts).insert(
        ReceiptsCompanion.insert(
          id: 'rec-1',
          expenseId: 'exp-1',
          localPath: imageReceiptFile.path,
          mimeType: const Value('image/jpeg'),
          createdAt: now,
        ),
      );
      await db.into(db.receipts).insert(
        ReceiptsCompanion.insert(
          id: 'rec-2',
          expenseId: 'exp-1',
          localPath: pdfReceiptFile.path,
          mimeType: const Value('application/pdf'),
          createdAt: now,
        ),
      );
      await db.into(db.recurringExpenses).insert(
        RecurringExpensesCompanion.insert(
          id: 'recur-1',
          description: 'Plano de saúde',
          amountInCents: 90000,
          category: 'saude',
          frequency: 'MENSAL',
          referenceDate: now,
          nextDueDate: DateTime(2026, 6, 10),
          dependentId: const Value('dep-1'),
          createdAt: now,
        ),
      );
      await db.into(db.filterFavorites).insert(
        FilterFavoritesCompanion.insert(
          id: 'fav-1',
          nome: 'Saúde 2026',
          categorias: const Value('["saude"]'),
          criadoEm: now,
          atualizadoEm: now,
        ),
      );
      await db.into(db.cnpjPreferences).insert(
        CnpjPreferencesCompanion.insert(
          cnpj: '12345678000199',
          category: 'saude',
          beneficiario: const Value('Clínica Saúde'),
          updatedAt: now,
        ),
      );
      await db.monthlyCheckinDao.upsertCheckin(
        year: 2026,
        month: 4,
        outcome: 'completed',
        now: now,
      );
      await db.accountantLinkDao.upsertState(
        AccountantLinkStateCompanion.insert(
          id: const Value(1),
          clientUid: const Value('client-1'),
          activeAccountantId: const Value('acc-1'),
          accountantName: const Value('Contador Exemplo'),
          accountantCrc: const Value('CRC-SP 123456/O-0'),
          inviteCode: const Value('CONT123'),
          consentVersion: const Value('2026-01'),
          consentAcceptedAt: Value(now),
          linkedAt: Value(now),
          status: const Value(AccountantLinkStatusValues.linked),
        ),
      );
      await db.syncOutboxDao.enqueueCoalesced(
        entityType: 'expense',
        entityId: 'exp-1',
        operation: 'upsert',
        payloadJson: '{"amountInCents":35000}',
        now: now,
      );
      await db.expenseReviewDao.upsertReview(
        expenseId: 'exp-1',
        accountantId: 'acc-1',
        status: ExpenseReviewStatusValues.approved,
        reviewedAt: now,
      );
      await db.appSettingsDao.setValue(
        AppSettingsKeys.onboardingCompleted,
        'true',
      );
      await db.appSettingsDao.setValue(
        AppSettingsKeys.biometricLockEnabled,
        'true',
      );
      await db.appSettingsDao.setValue(
        AppSettingsKeys.themeMode,
        'dark',
      );

      // Act.
      await service.eraseAllData();

      // Verify notifications cancelled.
      verify(() => notificationService.cancelMonthlyReminder()).called(1);
      verify(() => notificationService.cancelIrSeasonReminder()).called(1);
      verify(() => notificationService.cancelPriorMonthFollowup()).called(1);

      // Verify every user table is empty.
      expect(await db.select(db.expenses).get(), isEmpty);
      expect(await db.select(db.receipts).get(), isEmpty);
      expect(await db.select(db.dependents).get(), isEmpty);
      expect(await db.select(db.recurringExpenses).get(), isEmpty);
      expect(await db.select(db.filterFavorites).get(), isEmpty);
      expect(await db.select(db.cnpjPreferences).get(), isEmpty);
      expect(await db.select(db.monthlyCheckins).get(), isEmpty);
      expect(await db.select(db.expenseReviews).get(), isEmpty);
      expect(await db.select(db.syncOutbox).get(), isEmpty);
      expect(await db.select(db.accountantLinkState).get(), isEmpty);
      expect(await db.select(db.appSettings).get(), isEmpty);

      // Verify stored receipt files and staging directories are removed.
      expect(imageReceiptFile.existsSync(), isFalse);
      expect(pdfReceiptFile.existsSync(), isFalse);
      expect(orphanReceiptFile.existsSync(), isFalse);
      expect(stagedShareFile.existsSync(), isFalse);
      expect(stagedBackupFile.existsSync(), isFalse);

      // Verify database file and unrelated files were preserved.
      expect(dbPlaceholderFile.existsSync(), isTrue);
      expect(unrelatedFile.existsSync(), isTrue);

      // Verify tax reference configuration remains intact and usable.
      expect(FiscalYearTaxConfig.supportedYears, isNotEmpty);
      final resolution = FiscalYearTaxConfig.resolve(2025);
      expect(resolution.config.brackets, isNotEmpty);
      expect(resolution.config.dependentDeductionInCents, greaterThan(0));
    },
  );

  test(
    'still erases database and files if notification cancellation throws',
    () async {
      when(() => notificationService.cancelMonthlyReminder())
          .thenThrow(Exception('plugin unavailable'));

      final receiptFile = File(p.join(docsDir.path, 'receipt_fail_notif.jpg'))
        ..writeAsBytesSync([1, 2, 3]);
      await db.appSettingsDao.setValue(
        AppSettingsKeys.onboardingCompleted,
        'true',
      );

      await service.eraseAllData();

      expect(await db.select(db.appSettings).get(), isEmpty);
      expect(receiptFile.existsSync(), isFalse);
    },
  );
}
