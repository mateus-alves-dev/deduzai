import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/database/tables/accountant_link_state_table.dart';
import 'package:deduzai/core/database/tables/app_settings_table.dart';
import 'package:deduzai/core/database/tables/sync_outbox_table.dart';
import 'package:deduzai/core/storage/receipt_storage_helper.dart';
import 'package:deduzai/features/accountant_sync/data/accountant_cloud_gateways.dart';
import 'package:deduzai/features/accountant_sync/domain/accountant_sync_exceptions.dart';
import 'package:deduzai/features/accountant_sync/domain/models/outbox_item.dart';
import 'package:deduzai/features/accountant_sync/domain/outbox_sync_engine.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:path/path.dart' as p;

class MockSyncCloudGateway extends Mock implements SyncCloudGateway {}

void main() {
  late AppDatabase db;
  late MockSyncCloudGateway gateway;
  late Directory tempDir;
  late DateTime currentNow;
  late OutboxSyncEngine engine;

  setUpAll(() {
    registerFallbackValue(<String, dynamic>{});
    registerFallbackValue(<String, int>{});
  });

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    gateway = MockSyncCloudGateway();
    tempDir = await Directory.systemTemp.createTemp('outbox_sync_engine_test_');
    currentNow = DateTime(2026, 4, 10, 12);
    engine = OutboxSyncEngine(
      db,
      gateway,
      storageHelper: ReceiptStorageHelper(
        documentsDirectoryProvider: () async => tempDir,
      ),
      clock: () => currentNow,
    );
  });

  tearDown(() async {
    engine.dispose();
    await db.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  Future<void> seedLinkedState({
    String clientUid = 'uid-client-1',
    String accountantId = 'acc-1',
    String status = AccountantLinkStatusValues.linked,
  }) {
    return db.accountantLinkDao.upsertState(
      AccountantLinkStateCompanion.insert(
        clientUid: Value(clientUid),
        activeAccountantId: Value(accountantId),
        accountantName: const Value('Silva Contabilidade'),
        accountantCrc: const Value('CRC-SP 123456/O-0'),
        inviteCode: const Value('DEDUZ-SILVA'),
        consentVersion: const Value('2026-01'),
        consentAcceptedAt: Value(currentNow),
        linkedAt: Value(currentNow),
        status: Value(status),
      ),
    );
  }

  Future<File> createSizedFile(String name, int sizeBytes, {int fill = 7}) {
    final file = File(p.join(tempDir.path, name));
    final raf = file.openSync(mode: FileMode.write);
    try {
      if (sizeBytes > 0) {
        raf
          ..truncateSync(sizeBytes)
          ..setPositionSync(0)
          ..writeByteSync(fill);
      }
    } finally {
      raf.closeSync();
    }
    return Future.value(file);
  }

  group('OutboxSyncEngine unlinked isolation', () {
    test(
      'enqueueInitialBackfill and flush do zero cloud calls when unlinked',
      () async {
        await db.expenseDao.insertExpense(
          ExpensesCompanion.insert(
            id: 'exp-1',
            date: DateTime(2026, 3, 15),
            category: 'saude',
            amountInCents: 25000,
            description: 'Consulta médica',
            createdAt: currentNow,
          ),
        );
        await db.syncOutboxDao.enqueueCoalesced(
          entityType: OutboxEntityType.expense.value,
          entityId: 'exp-1',
          operation: OutboxOperation.upsert.value,
          payloadJson: '{"description":"Consulta"}',
          now: currentNow,
        );

        // Clear and test unlinked backfill from empty outbox.
        await db.syncOutboxDao.clearAll();
        await engine.enqueueInitialBackfill();
        expect(await db.syncOutboxDao.getAll(), isEmpty);

        // Even if a row is present, unlinked flush makes zero cloud calls.
        await db.syncOutboxDao.enqueueCoalesced(
          entityType: OutboxEntityType.expense.value,
          entityId: 'exp-1',
          operation: OutboxOperation.upsert.value,
          payloadJson: '{"description":"Consulta"}',
          now: currentNow,
        );
        final result = await engine.flush();
        expect(
          result,
          const OutboxFlushResult(
            syncedCount: 0,
            failedCount: 0,
            authExpired: false,
          ),
        );
        verifyZeroInteractions(gateway);
      },
    );

    test(
      'flush returns zero cloud calls when status is auth_expired',
      () async {
        await seedLinkedState(status: AccountantLinkStatusValues.authExpired);
        await db.syncOutboxDao.enqueueCoalesced(
          entityType: OutboxEntityType.expense.value,
          entityId: 'exp-1',
          operation: OutboxOperation.upsert.value,
          payloadJson: '{"description":"Consulta"}',
          now: currentNow,
        );

        final result = await engine.flush();
        expect(
          result,
          const OutboxFlushResult(
            syncedCount: 0,
            failedCount: 0,
            authExpired: false,
          ),
        );
        verifyZeroInteractions(gateway);
      },
    );
  });

  group('OutboxSyncEngine initial backfill & exclusions', () {
    test(
      'backfill queues synced datasets (including soft deletes) and '
      'excludes local-only preferences',
      () async {
        await seedLinkedState();

        // Active expense + soft-deleted expense.
        await db.expenseDao.insertExpense(
          ExpensesCompanion.insert(
            id: 'exp-active',
            date: DateTime(2026, 2, 10),
            category: 'saude',
            amountInCents: 35000,
            description: 'Exame de sangue',
            beneficiario: const Value('Lab Central'),
            cnpj: const Value('12345678000190'),
            createdAt: currentNow,
          ),
        );
        final deletedAt = currentNow.add(const Duration(hours: 1));
        await db.expenseDao.insertExpense(
          ExpensesCompanion.insert(
            id: 'exp-deleted',
            date: DateTime(2026, 1, 20),
            category: 'educacao',
            amountInCents: 120000,
            description: 'Mensalidade cancelada',
            createdAt: currentNow,
            updatedAt: Value(deletedAt),
            deletedAt: Value(deletedAt),
          ),
        );

        // Receipt.
        final receiptFile = await createSizedFile('receipt_1.jpg', 128);
        await db.receiptDao.insertReceipt(
          ReceiptsCompanion.insert(
            id: 'rec-1',
            expenseId: 'exp-active',
            localPath: receiptFile.path,
            mimeType: const Value('image/jpeg'),
            tamanhoBytes: const Value(128),
            ocrStatus: const Value('success'),
            createdAt: currentNow,
          ),
        );

        // Active + soft-deleted dependent.
        await db.dependentsDao.insertDependent(
          DependentsCompanion.insert(
            id: 'dep-active',
            name: 'Lucas Silva',
            relationship: 'FILHO',
            birthDate: DateTime(2016, 5, 12),
            createdAt: currentNow,
          ),
        );
        await db.dependentsDao.insertDependent(
          DependentsCompanion.insert(
            id: 'dep-deleted',
            name: 'Antigo Dependente',
            relationship: 'OUTRO',
            birthDate: DateTime(1990),
            createdAt: currentNow,
            updatedAt: Value(deletedAt),
            deletedAt: Value(deletedAt),
          ),
        );

        // Monthly check-in.
        await db.monthlyCheckinDao.upsertCheckin(
          year: 2026,
          month: 3,
          outcome: 'completed',
          now: currentNow,
        );

        // Gross annual income (included) vs local-only app settings (excluded).
        await db.appSettingsDao.setValue(
          AppSettingsKeys.grossAnnualIncome(2026),
          '12000000',
        );
        await db.appSettingsDao.setValue(
          AppSettingsKeys.grossAnnualIncome(2025),
          '9800000',
        );
        await db.appSettingsDao.setValue(
          AppSettingsKeys.grossAnnualIncome(2024),
          '',
        );
        await db.appSettingsDao.setValue(
          AppSettingsKeys.biometricLockEnabled,
          'true',
        );
        await db.appSettingsDao.setValue(
          AppSettingsKeys.biometricGracePeriod,
          'oneMinute',
        );
        await db.appSettingsDao.setValue(
          AppSettingsKeys.monthlyReminderEnabled,
          'true',
        );
        await db.appSettingsDao.setValue(
          AppSettingsKeys.reminderFrequency,
          'monthly',
        );
        await db.appSettingsDao.setValue(
          AppSettingsKeys.reminderTimeOfDay,
          'morning',
        );
        await db.appSettingsDao.setValue(AppSettingsKeys.themeMode, 'dark');

        // Excluded tables: filter_favorites, cnpj_preferences,
        // recurring_expenses.
        await db
            .into(db.filterFavorites)
            .insert(
              FilterFavoritesCompanion.insert(
                id: 'fav-1',
                nome: 'Somente Saúde',
                categorias: const Value('["saude"]'),
                criadoEm: currentNow,
                atualizadoEm: currentNow,
              ),
            );
        await db
            .into(db.cnpjPreferences)
            .insert(
              CnpjPreferencesCompanion.insert(
                cnpj: '12345678000190',
                category: 'saude',
                beneficiario: const Value('Lab Central'),
                updatedAt: currentNow,
              ),
            );
        await db
            .into(db.recurringExpenses)
            .insert(
              RecurringExpensesCompanion.insert(
                id: 'rec-exp-1',
                description: 'Plano de Saúde',
                amountInCents: 90000,
                category: 'saude',
                frequency: 'monthly',
                referenceDate: DateTime(2026, 1, 5),
                nextDueDate: DateTime(2026, 5, 5),
                createdAt: currentNow,
              ),
            );

        await engine.enqueueInitialBackfill();

        final outbox = await db.syncOutboxDao.getAll();
        final pairs = outbox.map((r) => (r.entityType, r.entityId)).toSet();
        expect(pairs, {
          ('expense', 'exp-active'),
          ('expense', 'exp-deleted'),
          ('receipt', 'rec-1'),
          ('dependent', 'dep-active'),
          ('dependent', 'dep-deleted'),
          ('monthly_checkin', '2026-03'),
          ('tax_profile', 'tax_profile'),
        });
        expect(outbox, hasLength(7));

        // Verify local-only keys never leaked into any outbox payload.
        for (final row in outbox) {
          expect(row.payloadJson, isNot(contains('fav-1')));
          expect(row.payloadJson, isNot(contains('Somente Saúde')));
          expect(row.payloadJson, isNot(contains('rec-exp-1')));
          expect(row.payloadJson, isNot(contains('biometric')));
          expect(row.payloadJson, isNot(contains('reminder')));
          expect(row.payloadJson, isNot(contains('theme_mode')));
          expect(row.payloadJson, isNot(contains('dark')));
        }

        // Flush and verify soft-deleted tombstones and taxProfile propagate.
        when(
          () => gateway.upsertExpense(
            clientUid: any(named: 'clientUid'),
            expenseId: any(named: 'expenseId'),
            data: any(named: 'data'),
          ),
        ).thenAnswer((_) async {});
        when(
          () => gateway.uploadReceiptFile(
            clientUid: any(named: 'clientUid'),
            storagePath: any(named: 'storagePath'),
            localPath: any(named: 'localPath'),
            mimeType: any(named: 'mimeType'),
          ),
        ).thenAnswer((_) async {});
        when(
          () => gateway.upsertReceipt(
            clientUid: any(named: 'clientUid'),
            receiptId: any(named: 'receiptId'),
            data: any(named: 'data'),
          ),
        ).thenAnswer((_) async {});
        when(
          () => gateway.upsertDependent(
            clientUid: any(named: 'clientUid'),
            dependentId: any(named: 'dependentId'),
            data: any(named: 'data'),
          ),
        ).thenAnswer((_) async {});
        when(
          () => gateway.upsertMonthlyCheckin(
            clientUid: any(named: 'clientUid'),
            yearMonth: any(named: 'yearMonth'),
            data: any(named: 'data'),
          ),
        ).thenAnswer((_) async {});
        when(
          () => gateway.upsertTaxProfile(
            clientUid: any(named: 'clientUid'),
            grossIncomeByYear: any(named: 'grossIncomeByYear'),
          ),
        ).thenAnswer((_) async {});

        final result = await engine.flush();
        expect(
          result,
          const OutboxFlushResult(
            syncedCount: 7,
            failedCount: 0,
            authExpired: false,
          ),
        );

        final deletedExpenseData =
            verify(
                  () => gateway.upsertExpense(
                    clientUid: 'uid-client-1',
                    expenseId: 'exp-deleted',
                    data: captureAny(named: 'data'),
                  ),
                ).captured.single
                as Map<String, dynamic>;
        expect(deletedExpenseData['deletedAt'], isNotNull);
        expect(deletedExpenseData['fiscalYear'], 2026);

        final deletedDepData =
            verify(
                  () => gateway.upsertDependent(
                    clientUid: 'uid-client-1',
                    dependentId: 'dep-deleted',
                    data: captureAny(named: 'data'),
                  ),
                ).captured.single
                as Map<String, dynamic>;
        expect(deletedDepData['deletedAt'], isNotNull);

        verify(
          () => gateway.upsertTaxProfile(
            clientUid: 'uid-client-1',
            grossIncomeByYear: {'2026': 12000000, '2025': 9800000},
          ),
        ).called(1);
      },
    );
  });

  group('OutboxSyncEngine receipt upload ordering & deduplication', () {
    test(
      'uploads binary before metadata, records SHA-256, and skips '
      'redundant upload on second flush',
      () async {
        await seedLinkedState();

        final file = File(p.join(tempDir.path, 'receipt_order.png'));
        final bytes = List<int>.generate(256, (i) => i % 251);
        await file.writeAsBytes(bytes);
        final expectedSha = sha256.convert(bytes).toString();
        const expectedPath = 'users/uid-client-1/receipts/rec-order.png';

        await db.expenseDao.insertExpense(
          ExpensesCompanion.insert(
            id: 'exp-1',
            date: DateTime(2026, 3),
            category: 'saude',
            amountInCents: 10000,
            description: 'Exame',
            createdAt: currentNow,
          ),
        );
        const stalePath =
            '/var/mobile/old-container/Documents/receipt_order.png';
        await db.receiptDao.insertReceipt(
          ReceiptsCompanion.insert(
            id: 'rec-order',
            expenseId: 'exp-1',
            // Simulate stale iOS container path resolved via basename fallback.
            localPath: stalePath,
            mimeType: const Value('image/png'),
            tamanhoBytes: Value(bytes.length),
            ocrStatus: const Value('success'),
            createdAt: currentNow,
          ),
        );

        await db.syncOutboxDao.enqueueCoalesced(
          entityType: OutboxEntityType.receipt.value,
          entityId: 'rec-order',
          operation: OutboxOperation.upsert.value,
          payloadJson: jsonEncode({
            'expenseId': 'exp-1',
            'localPath': stalePath,
            'mimeType': 'image/png',
            'ocrStatus': 'success',
            'createdAt': currentNow.toUtc().toIso8601String(),
          }),
          now: currentNow,
        );

        final callOrder = <String>[];
        when(
          () => gateway.uploadReceiptFile(
            clientUid: any(named: 'clientUid'),
            storagePath: any(named: 'storagePath'),
            localPath: any(named: 'localPath'),
            mimeType: any(named: 'mimeType'),
          ),
        ).thenAnswer((_) async {
          callOrder.add('uploadReceiptFile');
        });
        when(
          () => gateway.upsertReceipt(
            clientUid: any(named: 'clientUid'),
            receiptId: any(named: 'receiptId'),
            data: any(named: 'data'),
          ),
        ).thenAnswer((_) async {
          callOrder.add('upsertReceipt');
        });

        final firstFlush = await engine.flush();
        expect(firstFlush.syncedCount, 1);
        expect(callOrder, ['uploadReceiptFile', 'upsertReceipt']);

        verify(
          () => gateway.uploadReceiptFile(
            clientUid: 'uid-client-1',
            storagePath: expectedPath,
            localPath: file.path,
            mimeType: 'image/png',
          ),
        ).called(1);

        final committedMeta =
            verify(
                  () => gateway.upsertReceipt(
                    clientUid: 'uid-client-1',
                    receiptId: 'rec-order',
                    data: captureAny(named: 'data'),
                  ),
                ).captured.single
                as Map<String, dynamic>;
        expect(committedMeta['sha256'], expectedSha);
        expect(committedMeta['storagePath'], expectedPath);
        expect(committedMeta['mimeType'], 'image/png');
        expect(committedMeta['sizeBytes'], bytes.length);

        final localReceipt = await db.receiptDao.findById('rec-order');
        expect(localReceipt, isNotNull);
        expect(localReceipt!.sha256, expectedSha);
        expect(localReceipt.remoteStoragePath, expectedPath);
        expect(localReceipt.syncState, 'synced');

        // Re-enqueue the same unchanged receipt and flush again: binary upload
        // MUST be skipped while metadata commit still succeeds.
        await db.syncOutboxDao.enqueueCoalesced(
          entityType: OutboxEntityType.receipt.value,
          entityId: 'rec-order',
          operation: OutboxOperation.upsert.value,
          payloadJson: jsonEncode({
            'expenseId': 'exp-1',
            'localPath': file.path,
            'mimeType': 'image/png',
            'ocrStatus': 'success',
            'createdAt': currentNow.toUtc().toIso8601String(),
          }),
          now: currentNow,
        );

        final secondFlush = await engine.flush();
        expect(secondFlush.syncedCount, 1);
        verifyNever(
          () => gateway.uploadReceiptFile(
            clientUid: any(named: 'clientUid'),
            storagePath: any(named: 'storagePath'),
            localPath: any(named: 'localPath'),
            mimeType: any(named: 'mimeType'),
          ),
        );
        verify(
          () => gateway.upsertReceipt(
            clientUid: 'uid-client-1',
            receiptId: 'rec-order',
            data: any(named: 'data'),
          ),
        ).called(1);
      },
    );

    test(
      'infers application/pdf MIME type for .pdf receipt without mimeType',
      () async {
        await seedLinkedState();

        final pdfFile = await createSizedFile('receipt_doc.pdf', 512, fill: 37);
        await db.expenseDao.insertExpense(
          ExpensesCompanion.insert(
            id: 'exp-pdf',
            date: DateTime(2026, 3),
            category: 'educacao',
            amountInCents: 45000,
            description: 'Boleto escola',
            createdAt: currentNow,
          ),
        );
        await db.receiptDao.insertReceipt(
          ReceiptsCompanion.insert(
            id: 'rec-pdf',
            expenseId: 'exp-pdf',
            localPath: pdfFile.path,
            createdAt: currentNow,
          ),
        );

        await db.syncOutboxDao.enqueueCoalesced(
          entityType: OutboxEntityType.receipt.value,
          entityId: 'rec-pdf',
          operation: OutboxOperation.upsert.value,
          payloadJson: jsonEncode({
            'expenseId': 'exp-pdf',
            'localPath': pdfFile.path,
            'createdAt': currentNow.toUtc().toIso8601String(),
          }),
          now: currentNow,
        );

        when(
          () => gateway.uploadReceiptFile(
            clientUid: any(named: 'clientUid'),
            storagePath: any(named: 'storagePath'),
            localPath: any(named: 'localPath'),
            mimeType: any(named: 'mimeType'),
          ),
        ).thenAnswer((_) async {});
        when(
          () => gateway.upsertReceipt(
            clientUid: any(named: 'clientUid'),
            receiptId: any(named: 'receiptId'),
            data: any(named: 'data'),
          ),
        ).thenAnswer((_) async {});

        final result = await engine.flush();
        expect(result.syncedCount, 1);

        verify(
          () => gateway.uploadReceiptFile(
            clientUid: 'uid-client-1',
            storagePath: 'users/uid-client-1/receipts/rec-pdf.pdf',
            localPath: pdfFile.path,
            mimeType: 'application/pdf',
          ),
        ).called(1);
      },
    );
  });

  group('OutboxSyncEngine oversized receipt isolation', () {
    test(
      'marks >10 MB image and >20 MB PDF as failed_permanent while '
      'remaining valid items sync cleanly',
      () async {
        await seedLinkedState();

        final oversizedImage = await createSizedFile(
          'too_big.jpg',
          OutboxSyncEngine.maxImageBytes + 1,
        );
        final oversizedPdf = await createSizedFile(
          'too_big.pdf',
          OutboxSyncEngine.maxPdfBytes + 1,
        );
        final validPdf = await createSizedFile(
          'valid.pdf',
          OutboxSyncEngine.maxPdfBytes,
        );

        await db.expenseDao.insertExpense(
          ExpensesCompanion.insert(
            id: 'exp-ok',
            date: DateTime(2026, 3, 2),
            category: 'saude',
            amountInCents: 20000,
            description: 'Fisioterapia',
            createdAt: currentNow,
          ),
        );
        await db.receiptDao.insertReceipt(
          ReceiptsCompanion.insert(
            id: 'rec-big-img',
            expenseId: 'exp-ok',
            localPath: oversizedImage.path,
            mimeType: const Value('image/jpeg'),
            createdAt: currentNow,
          ),
        );
        await db.receiptDao.insertReceipt(
          ReceiptsCompanion.insert(
            id: 'rec-big-pdf',
            expenseId: 'exp-ok',
            localPath: oversizedPdf.path,
            mimeType: const Value('application/pdf'),
            createdAt: currentNow,
          ),
        );
        await db.receiptDao.insertReceipt(
          ReceiptsCompanion.insert(
            id: 'rec-valid-pdf',
            expenseId: 'exp-ok',
            localPath: validPdf.path,
            mimeType: const Value('application/pdf'),
            createdAt: currentNow,
          ),
        );

        await db.syncOutboxDao.enqueueCoalesced(
          entityType: OutboxEntityType.receipt.value,
          entityId: 'rec-big-img',
          operation: OutboxOperation.upsert.value,
          payloadJson: jsonEncode({
            'expenseId': 'exp-ok',
            'localPath': oversizedImage.path,
            'mimeType': 'image/jpeg',
          }),
          now: currentNow,
        );
        await db.syncOutboxDao.enqueueCoalesced(
          entityType: OutboxEntityType.receipt.value,
          entityId: 'rec-big-pdf',
          operation: OutboxOperation.upsert.value,
          payloadJson: jsonEncode({
            'expenseId': 'exp-ok',
            'localPath': oversizedPdf.path,
            'mimeType': 'application/pdf',
          }),
          now: currentNow.add(const Duration(seconds: 1)),
        );
        await db.syncOutboxDao.enqueueCoalesced(
          entityType: OutboxEntityType.expense.value,
          entityId: 'exp-ok',
          operation: OutboxOperation.upsert.value,
          payloadJson: jsonEncode({'description': 'Fisioterapia'}),
          now: currentNow.add(const Duration(seconds: 2)),
        );
        await db.syncOutboxDao.enqueueCoalesced(
          entityType: OutboxEntityType.receipt.value,
          entityId: 'rec-valid-pdf',
          operation: OutboxOperation.upsert.value,
          payloadJson: jsonEncode({
            'expenseId': 'exp-ok',
            'localPath': validPdf.path,
            'mimeType': 'application/pdf',
          }),
          now: currentNow.add(const Duration(seconds: 3)),
        );

        when(
          () => gateway.upsertExpense(
            clientUid: any(named: 'clientUid'),
            expenseId: any(named: 'expenseId'),
            data: any(named: 'data'),
          ),
        ).thenAnswer((_) async {});
        when(
          () => gateway.uploadReceiptFile(
            clientUid: any(named: 'clientUid'),
            storagePath: any(named: 'storagePath'),
            localPath: any(named: 'localPath'),
            mimeType: any(named: 'mimeType'),
          ),
        ).thenAnswer((_) async {});
        when(
          () => gateway.upsertReceipt(
            clientUid: any(named: 'clientUid'),
            receiptId: any(named: 'receiptId'),
            data: any(named: 'data'),
          ),
        ).thenAnswer((_) async {});

        final result = await engine.flush();
        expect(
          result,
          const OutboxFlushResult(
            syncedCount: 2,
            failedCount: 2,
            authExpired: false,
          ),
        );

        final remaining = await db.syncOutboxDao.getAll();
        expect(remaining, hasLength(2));
        for (final row in remaining) {
          expect(row.status, SyncOutboxStatusValues.failedPermanent);
          expect(
            row.lastError,
            'Arquivo excede o limite de envio na nuvem '
            '(10 MB para imagens, 20 MB para PDFs).',
          );
        }

        expect(
          (await db.receiptDao.findById('rec-big-img'))!.syncState,
          'failed_oversized',
        );
        expect(
          (await db.receiptDao.findById('rec-big-pdf'))!.syncState,
          'failed_oversized',
        );
        expect(
          (await db.receiptDao.findById('rec-valid-pdf'))!.syncState,
          'synced',
        );

        verify(
          () => gateway.uploadReceiptFile(
            clientUid: 'uid-client-1',
            storagePath: 'users/uid-client-1/receipts/rec-valid-pdf.pdf',
            localPath: validPdf.path,
            mimeType: 'application/pdf',
          ),
        ).called(1);
        verify(
          () => gateway.upsertExpense(
            clientUid: 'uid-client-1',
            expenseId: 'exp-ok',
            data: any(named: 'data'),
          ),
        ).called(1);
      },
    );
  });

  group('OutboxSyncEngine retry backoff & auth expiration', () {
    test('backoffForAttempt computes bounded exponential durations', () {
      expect(
        OutboxSyncEngine.backoffForAttempt(1),
        const Duration(seconds: 5),
      );
      expect(
        OutboxSyncEngine.backoffForAttempt(2),
        const Duration(seconds: 10),
      );
      expect(
        OutboxSyncEngine.backoffForAttempt(3),
        const Duration(seconds: 20),
      );
      expect(
        OutboxSyncEngine.backoffForAttempt(4),
        const Duration(seconds: 40),
      );
      expect(
        OutboxSyncEngine.backoffForAttempt(5),
        const Duration(seconds: 80),
      );
      expect(
        OutboxSyncEngine.backoffForAttempt(6),
        const Duration(seconds: 160),
      );
      expect(
        OutboxSyncEngine.backoffForAttempt(7),
        const Duration(seconds: 300),
      );
      expect(
        OutboxSyncEngine.backoffForAttempt(20),
        const Duration(seconds: 300),
      );
    });

    test(
      'transient failures apply exponential backoff and mark failed_permanent '
      'after 5 attempts',
      () async {
        await seedLinkedState();

        await db.syncOutboxDao.enqueueCoalesced(
          entityType: OutboxEntityType.expense.value,
          entityId: 'exp-retry',
          operation: OutboxOperation.upsert.value,
          payloadJson: '{"description":"Retry"}',
          now: currentNow,
        );

        when(
          () => gateway.upsertExpense(
            clientUid: any(named: 'clientUid'),
            expenseId: any(named: 'expenseId'),
            data: any(named: 'data'),
          ),
        ).thenThrow(Exception('transient-network'));

        final expectedSeconds = [5, 10, 20, 40];
        for (var attempt = 1; attempt <= 4; attempt++) {
          final res = await engine.flush();
          expect(res.failedCount, 1);
          final row = (await db.syncOutboxDao.getAll()).single;
          expect(row.status, SyncOutboxStatusValues.pending);
          expect(row.attemptCount, attempt);
          expect(
            row.nextRetryAt,
            currentNow.add(Duration(seconds: expectedSeconds[attempt - 1])),
          );

          // Flushing 1 second before nextRetryAt skips the item completely.
          currentNow = row.nextRetryAt!.subtract(const Duration(seconds: 1));
          final skipped = await engine.flush();
          expect(skipped.syncedCount, 0);
          expect(skipped.failedCount, 0);

          // Advance to exact nextRetryAt for next attempt.
          currentNow = row.nextRetryAt!;
        }

        // Attempt 5 exhausts maxRetryAttempts and marks failed_permanent.
        final finalRes = await engine.flush();
        expect(finalRes.failedCount, 1);
        final finalRow = (await db.syncOutboxDao.getAll()).single;
        expect(finalRow.status, SyncOutboxStatusValues.failedPermanent);
        expect(finalRow.attemptCount, OutboxSyncEngine.maxRetryAttempts);
        expect(finalRow.lastError, contains('transient-network'));
      },
    );

    test(
      'SyncAuthExpiredException preserves pending item, sets auth_expired, '
      'and aborts further batches',
      () async {
        await seedLinkedState();

        for (var i = 1; i <= 4; i++) {
          await db.syncOutboxDao.enqueueCoalesced(
            entityType: OutboxEntityType.expense.value,
            entityId: 'exp-$i',
            operation: OutboxOperation.upsert.value,
            payloadJson: '{"i":$i}',
            now: currentNow.add(Duration(seconds: i)),
          );
        }

        when(
          () => gateway.upsertExpense(
            clientUid: any(named: 'clientUid'),
            expenseId: 'exp-1',
            data: any(named: 'data'),
          ),
        ).thenAnswer((_) async {});
        when(
          () => gateway.upsertExpense(
            clientUid: any(named: 'clientUid'),
            expenseId: 'exp-2',
            data: any(named: 'data'),
          ),
        ).thenThrow(const SyncAuthExpiredException());

        final result = await engine.flush();
        expect(
          result,
          const OutboxFlushResult(
            syncedCount: 1,
            failedCount: 0,
            authExpired: true,
          ),
        );

        final link = await db.accountantLinkDao.getState();
        expect(link!.status, AccountantLinkStatusValues.authExpired);
        expect(link.lastSyncedAt, isNull);

        final remaining = await db.syncOutboxDao.getAll();
        expect(
          remaining.map((r) => r.entityId).toList(),
          ['exp-2', 'exp-3', 'exp-4'],
        );
        final exp2 = remaining.firstWhere((r) => r.entityId == 'exp-2');
        expect(exp2.status, SyncOutboxStatusValues.pending);
        expect(exp2.attemptCount, 0);

        verifyNever(
          () => gateway.upsertExpense(
            clientUid: any(named: 'clientUid'),
            expenseId: 'exp-3',
            data: any(named: 'data'),
          ),
        );
      },
    );
  });

  group('OutboxSyncEngine check-ins, progress, and concurrency', () {
    test(
      'processes monthly_checkin delete, resets stuck in_flight, emits '
      'progress, and coalesces concurrent flush calls',
      () async {
        await seedLinkedState();

        await db.syncOutboxDao.enqueueCoalesced(
          entityType: OutboxEntityType.monthlyCheckin.value,
          entityId: '2026-02',
          operation: OutboxOperation.delete.value,
          payloadJson: '{}',
          now: currentNow,
        );
        // Simulate a crashed in_flight item.
        await db.syncOutboxDao.claimNextBatch(limit: 1, now: currentNow);

        await db.syncOutboxDao.enqueueCoalesced(
          entityType: OutboxEntityType.expense.value,
          entityId: 'exp-conc',
          operation: OutboxOperation.upsert.value,
          payloadJson: '{"description":"Dentista"}',
          now: currentNow.add(const Duration(seconds: 1)),
        );

        final gate = Completer<void>();
        when(
          () => gateway.deleteMonthlyCheckin(
            clientUid: any(named: 'clientUid'),
            yearMonth: any(named: 'yearMonth'),
          ),
        ).thenAnswer((_) => gate.future);
        when(
          () => gateway.upsertExpense(
            clientUid: any(named: 'clientUid'),
            expenseId: any(named: 'expenseId'),
            data: any(named: 'data'),
          ),
        ).thenAnswer((_) async {});

        final progressHistory = <OutboxSyncProgress>[];
        void listener() => progressHistory.add(engine.progressListenable.value);
        engine.progressListenable.addListener(listener);
        addTearDown(() => engine.progressListenable.removeListener(listener));

        final future1 = engine.flush();
        final future2 = engine.flush();
        await pumpEventQueue();
        expect(engine.progressListenable.value.isSyncing, isTrue);

        gate.complete();
        final results = await Future.wait([future1, future2]);
        expect(results[0], results[1]);
        expect(results[0].syncedCount, 2);

        verify(
          () => gateway.deleteMonthlyCheckin(
            clientUid: 'uid-client-1',
            yearMonth: '2026-02',
          ),
        ).called(1);
        verify(
          () => gateway.upsertExpense(
            clientUid: 'uid-client-1',
            expenseId: 'exp-conc',
            data: any(named: 'data'),
          ),
        ).called(1);

        expect(progressHistory.first.isSyncing, isTrue);
        expect(progressHistory.first.totalCount, 2);
        expect(progressHistory.last.isSyncing, isFalse);
        expect(progressHistory.last.processedCount, 2);
        expect(progressHistory.last.totalCount, 2);

        final link = await db.accountantLinkDao.getState();
        expect(link!.lastSyncedAt, currentNow);
      },
    );
  });
}
