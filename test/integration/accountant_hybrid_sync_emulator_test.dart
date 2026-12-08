import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/database/tables/app_settings_table.dart';
import 'package:deduzai/core/database/tables/expense_reviews_table.dart';
import 'package:deduzai/core/database/tables/sync_outbox_table.dart';
import 'package:deduzai/core/domain/models/category.dart';
import 'package:deduzai/core/domain/models/expense_origem.dart';
import 'package:deduzai/core/domain/models/ocr_result.dart';
import 'package:deduzai/core/domain/models/relationship.dart';
import 'package:deduzai/core/storage/receipt_storage_helper.dart';
import 'package:deduzai/features/accountant_sync/data/accountant_auth_service.dart';
import 'package:deduzai/features/accountant_sync/data/cloud_fiscal_year_config_service.dart';
import 'package:deduzai/features/accountant_sync/domain/accountant_link_service.dart';
import 'package:deduzai/features/accountant_sync/domain/accountant_sync_exceptions.dart';
import 'package:deduzai/features/accountant_sync/domain/expense_review_sync_service.dart';
import 'package:deduzai/features/accountant_sync/domain/models/expense_review.dart';
import 'package:deduzai/features/accountant_sync/domain/outbox_sync_engine.dart';
import 'package:deduzai/features/accountant_sync/domain/sync_outbox_enqueuer.dart';
import 'package:deduzai/features/dependents/domain/dependent_service.dart';
import 'package:deduzai/features/expense_entry/domain/expense_service.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:pdf/widgets.dart' as pdf;

import 'support/emulator_rest_cloud_gateway.dart';

void main() {
  final emulatorConfigured = Platform.environment.containsKey(
    'FIRESTORE_EMULATOR_HOST',
  );

  late AppDatabase db;
  late Directory tempDir;
  late ReceiptStorageHelper storageHelper;
  late EmulatorHarness harness;
  late EmulatorAuthGateway authGateway;
  late EmulatorFunctionsGateway functionsGateway;
  late EmulatorSyncCloudGateway syncCloudGateway;
  late EmulatorReviewCloudGateway reviewCloudGateway;
  late SyncOutboxEnqueuer enqueuer;
  late ExpenseService expenseService;
  late DependentService dependentService;
  late AccountantAuthService authService;
  late OutboxSyncEngine outboxSyncEngine;
  late AccountantLinkService linkService;
  late ExpenseReviewSyncService reviewSyncService;

  setUp(() async {
    if (!emulatorConfigured) return;

    db = AppDatabase.forTesting(NativeDatabase.memory());
    tempDir = await Directory.systemTemp.createTemp('deduzai_emu_it_');
    storageHelper = ReceiptStorageHelper(
      documentsDirectoryProvider: () async => tempDir,
    );

    harness = EmulatorHarness();
    await harness.clearAllEmulators();

    authGateway = EmulatorAuthGateway();
    functionsGateway = EmulatorFunctionsGateway(authGateway: authGateway);
    syncCloudGateway = EmulatorSyncCloudGateway(authGateway: authGateway);
    reviewCloudGateway = EmulatorReviewCloudGateway(
      authGateway: authGateway,
      pollInterval: const Duration(milliseconds: 100),
    );

    enqueuer = SyncOutboxEnqueuer(
      linkDao: db.accountantLinkDao,
      outboxDao: db.syncOutboxDao,
      reviewDao: db.expenseReviewDao,
    );
    expenseService = ExpenseService(
      db.expenseDao,
      db.receiptDao,
      syncEnqueuer: enqueuer,
    );
    dependentService = DependentService(
      db.dependentsDao,
      syncEnqueuer: enqueuer,
    );
    authService = AccountantAuthService(authGateway: authGateway);
    outboxSyncEngine = OutboxSyncEngine(
      db,
      syncCloudGateway,
      storageHelper: storageHelper,
    );
    linkService = AccountantLinkService(
      linkDao: db.accountantLinkDao,
      outboxDao: db.syncOutboxDao,
      reviewDao: db.expenseReviewDao,
      functionsGateway: functionsGateway,
      authService: authService,
      onInitialBackfill: outboxSyncEngine.enqueueInitialBackfill,
    );
    reviewSyncService = ExpenseReviewSyncService(
      db: db,
      reviewGateway: reviewCloudGateway,
    );
  });

  tearDown(() async {
    if (!emulatorConfigured) return;

    await reviewSyncService.dispose();
    outboxSyncEngine.dispose();
    reviewCloudGateway.close();
    syncCloudGateway.close();
    functionsGateway.close();
    authGateway.close();
    harness.close();
    await db.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  Future<File> writeSampleImage(String fileName, {int seed = 1}) async {
    final file = File(p.join(tempDir.path, fileName));
    final bytes = Uint8List.fromList([
      0xFF,
      0xD8,
      0xFF,
      0xE0,
      for (var i = 0; i < 64; i++) (i + seed) % 251,
      0xFF,
      0xD9,
    ]);
    await file.writeAsBytes(bytes);
    return file;
  }

  Future<File> writeSamplePdf(String fileName, String title) async {
    final document = pdf.Document()
      ..addPage(
        pdf.Page(
          build: (_) => pdf.Text(title),
        ),
      );
    final file = File(p.join(tempDir.path, fileName));
    await file.writeAsBytes(await document.save());
    return file;
  }

  Future<({EmulatorAuthSession accA, EmulatorAuthSession accB})>
  seedAccountantsAndInvites() async {
    await harness.seedFirestoreDoc('accountants/acc-inactive', {
      'displayName': 'Inativo Contabilidade',
      'crc': 'CRC-SP 000001/O-0',
      'inviteCode': 'DEDUZ-INACTIVE',
      'planStatus': 'inactive',
      'maxClients': 5,
      'activeClientsCount': 0,
    });
    await harness.seedFirestoreDoc('accountantInvites/DEDUZ-INACTIVE', {
      'accountantId': 'acc-inactive',
      'active': true,
      'displayName': 'Inativo Contabilidade',
      'crc': 'CRC-SP 000001/O-0',
    });

    await harness.seedFirestoreDoc('accountants/acc-full', {
      'displayName': 'Lotado Contabilidade',
      'crc': 'CRC-SP 000002/O-0',
      'inviteCode': 'DEDUZ-FULL',
      'planStatus': 'active',
      'maxClients': 1,
      'activeClientsCount': 1,
    });
    await harness.seedFirestoreDoc('accountantInvites/DEDUZ-FULL', {
      'accountantId': 'acc-full',
      'active': true,
      'displayName': 'Lotado Contabilidade',
      'crc': 'CRC-SP 000002/O-0',
    });

    await harness.seedFirestoreDoc('accountants/acc-a', {
      'displayName': 'Escritório Alfa',
      'crc': 'CRC-SP 111111/O-1',
      'inviteCode': 'DEDUZ-A',
      'planStatus': 'active',
      'maxClients': 1,
      'activeClientsCount': 0,
    });
    await harness.seedFirestoreDoc('accountantInvites/DEDUZ-A', {
      'accountantId': 'acc-a',
      'active': true,
      'displayName': 'Escritório Alfa',
      'crc': 'CRC-SP 111111/O-1',
    });

    await harness.seedFirestoreDoc('accountants/acc-b', {
      'displayName': 'Escritório Beta',
      'crc': 'CRC-RJ 222222/O-2',
      'inviteCode': 'DEDUZ-B',
      'planStatus': 'active',
      'maxClients': 5,
      'activeClientsCount': 0,
    });
    await harness.seedFirestoreDoc('accountantInvites/DEDUZ-B', {
      'accountantId': 'acc-b',
      'active': true,
      'displayName': 'Escritório Beta',
      'crc': 'CRC-RJ 222222/O-2',
    });

    final accA = await harness.createAccountantSession(
      email: 'acca@deduzai.test',
      password: 'password123',
      accountantId: 'acc-a',
    );
    final accB = await harness.createAccountantSession(
      email: 'accb@deduzai.test',
      password: 'password123',
      accountantId: 'acc-b',
    );
    return (accA: accA, accB: accB);
  }

  ExpenseReview reviewRowToDomain(ExpenseReviewRow row) {
    DeductionCategory? suggestedCategory;
    final rawCategory = row.suggestedCategory;
    if (rawCategory != null) {
      for (final category in DeductionCategory.values) {
        if (category.name == rawCategory) {
          suggestedCategory = category;
          break;
        }
      }
    }
    return ExpenseReview(
      expenseId: row.expenseId,
      accountantId: row.accountantId,
      status: ExpenseReviewStatus.fromValue(row.status),
      reviewedAt: row.reviewedAt,
      note: row.note,
      suggestedCategory: suggestedCategory,
      expenseUpdatedAtAtReview: row.expenseUpdatedAtAtReview,
      localResubmitted: row.localResubmitted,
    );
  }

  group(
    'Accountant hybrid sync Firebase Emulator integration',
    skip: emulatorConfigured
        ? null
        : 'Requires Firebase Emulator Suite (FIRESTORE_EMULATOR_HOST)',
    () {
      test(
        'completes full Task 7.3 lifecycle from organic offline usage through '
        'link, backfill, review/edit, switch, unlink, and cloud deletion',
        () async {
          // 1. Organic offline usage (unlinked: zero outbox entries).
          expect(await db.accountantLinkDao.isLinked(), isFalse);
          expect(await linkService.isLinked(), isFalse);

          final depId = await dependentService.create(
            name: 'Maria Silva',
            relationship: Relationship.filho,
            birthDate: DateTime(2018, 5, 10),
          );

          final imgFile1 = await writeSampleImage('receipt_offline_1.jpg');
          final pdfFile2 = await writeSamplePdf(
            'receipt_offline_2.pdf',
            'Recibo Escolar 2026',
          );

          await expenseService.createExpense(
            date: DateTime(2026, 3, 10),
            category: DeductionCategory.saude,
            amountInCents: 35000,
            description: 'Consulta médica',
            beneficiario: 'Clínica Vida',
            imagePath: imgFile1.path,
            ocrStatus: OcrStatus.success,
          );
          await expenseService.createExpense(
            date: DateTime(2026, 3, 15),
            category: DeductionCategory.educacao,
            amountInCents: 120000,
            description: 'Mensalidade escolar',
            beneficiario: 'Colégio Horizonte',
            dependentId: depId,
            origem: ExpenseOrigem.ocr,
            imagePath: pdfFile2.path,
            mimeType: 'application/pdf',
            ocrStatus: OcrStatus.success,
          );

          await db.monthlyCheckinDao.upsertCheckin(
            year: 2026,
            month: 3,
            outcome: 'completed',
          );
          final offlineCheckin = await db.monthlyCheckinDao.getByMonth(2026, 3);
          expect(offlineCheckin, isNotNull);
          await enqueuer.enqueueMonthlyCheckin(offlineCheckin!);

          await db.appSettingsDao.setValue(
            AppSettingsKeys.grossAnnualIncome(2026),
            '12000000',
          );
          await db.appSettingsDao.setValue(
            AppSettingsKeys.themeMode,
            'dark',
          );
          await enqueuer.enqueueTaxProfileFromDao(db.appSettingsDao);

          expect(await db.syncOutboxDao.getAll(), isEmpty);
          expect(await db.accountantLinkDao.isLinked(), isFalse);

          // 2. Seed emulator state (accountants, invites, custom claims).
          final accountants = await seedAccountantsAndInvites();

          // 3. Rejection checks before linking (local DB stays untouched).
          await expectLater(
            () => linkService.validateInviteCode('DEDUZ-INACTIVE'),
            throwsA(
              isA<AccountantLinkException>().having(
                (e) => e.reason,
                'reason',
                AccountantLinkErrorReason.inactivePlan,
              ),
            ),
          );
          await expectLater(
            () => linkService.validateInviteCode('DEDUZ-FULL'),
            throwsA(
              isA<AccountantLinkException>().having(
                (e) => e.reason,
                'reason',
                AccountantLinkErrorReason.capacityReached,
              ),
            ),
          );
          await expectLater(
            () => linkService.validateInviteCode('DEDUZ-NONE'),
            throwsA(
              isA<AccountantLinkException>().having(
                (e) => e.reason,
                'reason',
                AccountantLinkErrorReason.notFound,
              ),
            ),
          );
          expect(await db.accountantLinkDao.getState(), isNull);
          expect(await db.accountantLinkDao.isLinked(), isFalse);
          expect(await db.syncOutboxDao.getAll(), isEmpty);

          final validatedA = await linkService.validateInviteCode(' deduz-a ');
          expect(validatedA.accountantId, 'acc-a');
          expect(validatedA.displayName, 'Escritório Alfa');

          // 4. Taxpayer Auth + LGPD consent + Link Accountant A + Backfill.
          final taxpayer = await authService.signInWithEmail(
            email: 'contribuinte@deduzai.test',
            password: 'password123',
            createIfMissing: true,
          );
          final clientUid = taxpayer.uid;
          expect(authGateway.idToken, isNotNull);

          // Linking a full accountant while signed in also rejects cleanly.
          await expectLater(
            () => linkService.linkAccountant(inviteCode: 'DEDUZ-FULL'),
            throwsA(
              isA<AccountantLinkException>().having(
                (e) => e.reason,
                'reason',
                AccountantLinkErrorReason.capacityReached,
              ),
            ),
          );
          expect(await db.accountantLinkDao.isLinked(), isFalse);

          final linkInfoA = await linkService.linkAccountant(
            inviteCode: 'DEDUZ-A',
          );
          expect(linkInfoA.isLinked, isTrue);
          expect(linkInfoA.activeAccountantId, 'acc-a');
          expect(
            linkInfoA.consentVersion,
            AccountantLinkService.currentConsentVersion,
          );
          expect(await db.syncOutboxDao.getAll(), hasLength(7));

          final backfillFlush = await outboxSyncEngine.flush();
          expect(backfillFlush.syncedCount, 7);
          expect(backfillFlush.failedCount, 0);
          expect(backfillFlush.authExpired, isFalse);
          expect(await db.syncOutboxDao.getAll(), isEmpty);

          final localExpenses = await db.expenseDao.getAll();
          final exp1 = localExpenses.firstWhere(
            (e) => e.description == 'Consulta médica',
          );
          final exp2 = localExpenses.firstWhere(
            (e) => e.description == 'Mensalidade escolar',
          );
          final receiptsByExp = await db.receiptDao.getReceiptsByExpenseIds([
            exp1.id,
            exp2.id,
          ]);
          final rec1 = receiptsByExp[exp1.id]!.single;
          final rec2 = receiptsByExp[exp2.id]!.single;

          // Verify Firestore docs & SHA-256 metadata.
          final (userStatus, userData) = await harness.getFirestoreDocAsToken(
            'users/$clientUid',
            authGateway.idToken,
          );
          expect(userStatus, 200);
          expect(userData!['activeAccountantId'], 'acc-a');
          expect(
            userData['consentVersion'],
            AccountantLinkService.currentConsentVersion,
          );
          expect(userData['taxProfile'], {
            'grossIncomeByYear': {'2026': 12000000},
          });
          expect(userData.containsKey(AppSettingsKeys.themeMode), isFalse);

          final (exp1Status, exp1Remote) = await harness.getFirestoreDocAsToken(
            'users/$clientUid/expenses/${exp1.id}',
            authGateway.idToken,
          );
          expect(exp1Status, 200);
          expect(exp1Remote!['fiscalYear'], 2026);
          expect(exp1Remote['amountInCents'], 35000);

          final expectedSha1 = sha256
              .convert(await imgFile1.readAsBytes())
              .toString();
          final expectedSha2 = sha256
              .convert(await pdfFile2.readAsBytes())
              .toString();

          final (rec1Status, rec1Remote) = await harness.getFirestoreDocAsToken(
            'users/$clientUid/receipts/${rec1.id}',
            authGateway.idToken,
          );
          expect(rec1Status, 200);
          expect(rec1Remote!['sha256'], expectedSha1);
          expect(
            rec1Remote['storagePath'],
            'users/$clientUid/receipts/${rec1.id}.jpg',
          );

          final (rec2Status, rec2Remote) = await harness.getFirestoreDocAsToken(
            'users/$clientUid/receipts/${rec2.id}',
            authGateway.idToken,
          );
          expect(rec2Status, 200);
          expect(rec2Remote!['sha256'], expectedSha2);
          expect(rec2Remote['mimeType'], 'application/pdf');
          expect(
            rec2Remote['storagePath'],
            'users/$clientUid/receipts/${rec2.id}.pdf',
          );

          final (depStatus, depRemote) = await harness.getFirestoreDocAsToken(
            'users/$clientUid/dependents/$depId',
            authGateway.idToken,
          );
          expect(depStatus, 200);
          expect(depRemote!['name'], 'Maria Silva');

          final (chkStatus, chkRemote) = await harness.getFirestoreDocAsToken(
            'users/$clientUid/monthly_checkins/2026-03',
            authGateway.idToken,
          );
          expect(chkStatus, 200);
          expect(chkRemote!['outcome'], 'completed');

          // Verify Storage binaries exist (200) and match uploaded bytes.
          final (imgDownStatus, imgDownBytes) = await harness
              .downloadStorageBytesAsToken(
                'users/$clientUid/receipts/${rec1.id}.jpg',
                authGateway.idToken,
              );
          expect(imgDownStatus, 200);
          expect(imgDownBytes, await imgFile1.readAsBytes());

          final (pdfDownStatus, pdfDownBytes) = await harness
              .downloadStorageBytesAsToken(
                'users/$clientUid/receipts/${rec2.id}.pdf',
                authGateway.idToken,
              );
          expect(pdfDownStatus, 200);
          expect(pdfDownBytes, await pdfFile2.readAsBytes());

          // 5. Incremental linked sync.
          final imgFile3 = await writeSampleImage(
            'receipt_linked_3.jpg',
            seed: 9,
          );
          await expenseService.createExpense(
            date: DateTime(2026, 4, 2),
            category: DeductionCategory.saude,
            amountInCents: 18000,
            description: 'Exame laboratorial',
            beneficiario: 'Lab Central',
            cnpj: '99888777000166',
            imagePath: imgFile3.path,
          );
          expect(await db.syncOutboxDao.getAll(), hasLength(2));

          final incFlush = await outboxSyncEngine.flush();
          expect(incFlush.syncedCount, 2);
          expect(incFlush.failedCount, 0);

          final exp3 = (await db.expenseDao.getAll()).firstWhere(
            (e) => e.description == 'Exame laboratorial',
          );
          final rec3 = (await db.receiptDao.getReceiptsByExpenseIds([
            exp3.id,
          ]))[exp3.id]!.single;

          expect(
            (await harness.getFirestoreDocAsToken(
              'users/$clientUid/expenses/${exp3.id}',
              authGateway.idToken,
            )).$1,
            200,
          );
          expect(
            await harness.downloadStorageAsToken(
              'users/$clientUid/receipts/${rec3.id}.jpg',
              authGateway.idToken,
            ),
            200,
          );

          // 6. Partitioned ownership & needs_fix review.
          expect(
            (await harness.getFirestoreDocAsToken(
              'users/$clientUid/expenses/${exp1.id}',
              accountants.accA.idToken,
            )).$1,
            200,
          );
          expect(
            await harness.downloadStorageAsToken(
              'users/$clientUid/receipts/${rec1.id}.jpg',
              accountants.accA.idToken,
            ),
            200,
          );
          expect(
            await harness.downloadStorageAsToken(
              'users/$clientUid/receipts/${rec2.id}.pdf',
              accountants.accA.idToken,
            ),
            200,
          );

          // Accountant B (not linked) is denied read access.
          expect(
            (await harness.getFirestoreDocAsToken(
              'users/$clientUid/expenses/${exp1.id}',
              accountants.accB.idToken,
            )).$1,
            403,
          );
          expect(
            await harness.downloadStorageAsToken(
              'users/$clientUid/receipts/${rec1.id}.jpg',
              accountants.accB.idToken,
            ),
            403,
          );

          // Accountant A cannot mutate taxpayer-owned expenses (403).
          expect(
            await harness.writeFirestoreDocAsToken(
              'users/$clientUid/expenses/${exp1.id}',
              {'amountInCents': 1},
              accountants.accA.idToken,
            ),
            403,
          );

          // Taxpayer cannot forge or write reviews (403).
          final review1At = DateTime.utc(2026, 6, 1, 10);
          expect(
            await harness.writeFirestoreDocAsToken(
              'users/$clientUid/reviews/${exp1.id}',
              {
                'accountantId': 'acc-a',
                'status': 'approved',
                'note': null,
                'suggestedCategory': null,
                'updatedAt': review1At,
              },
              authGateway.idToken,
            ),
            403,
          );

          // Accountant A writes needs_fix review (200).
          expect(
            await harness.writeFirestoreDocAsToken(
              'users/$clientUid/reviews/${exp1.id}',
              {
                'accountantId': 'acc-a',
                'status': 'needs_fix',
                'note': 'Falta CNPJ',
                'suggestedCategory': 'saude',
                'updatedAt': review1At,
              },
              accountants.accA.idToken,
            ),
            200,
          );

          // 7. Taxpayer review sync, edit & re-review.
          await reviewSyncService.refreshOnce();
          var localReview = await db.expenseReviewDao.getByExpenseId(exp1.id);
          expect(localReview, isNotNull);
          expect(localReview!.status, ExpenseReviewStatusValues.needsFix);
          expect(localReview.note, 'Falta CNPJ');
          expect(localReview.suggestedCategory, DeductionCategory.saude.name);
          expect(localReview.localResubmitted, isFalse);
          expect(
            reviewRowToDomain(localReview).displayLabel,
            'Precisa de ajuste',
          );

          await expenseService.updateExpense(
            existing: exp1,
            date: exp1.date,
            category: DeductionCategory.saude,
            amountInCents: exp1.amountInCents,
            description: exp1.description,
            beneficiario: exp1.beneficiario,
            cnpj: '11222333000181',
            dependentId: exp1.dependentId,
          );

          localReview = await db.expenseReviewDao.getByExpenseId(exp1.id);
          expect(localReview, isNotNull);
          expect(localReview!.localResubmitted, isTrue);
          expect(
            reviewRowToDomain(localReview).displayLabel,
            'Reenviado para revisão',
          );

          final editFlush = await outboxSyncEngine.flush();
          expect(editFlush.syncedCount, 1);
          final (_, updatedExpRemote) = await harness.getFirestoreDocAsToken(
            'users/$clientUid/expenses/${exp1.id}',
            accountants.accA.idToken,
          );
          expect(updatedExpRemote!['cnpj'], '11222333000181');

          final review2At = DateTime.utc(2026, 6, 1, 10, 5);
          expect(
            await harness.writeFirestoreDocAsToken(
              'users/$clientUid/reviews/${exp1.id}',
              {
                'accountantId': 'acc-a',
                'status': 'approved',
                'note': null,
                'suggestedCategory': null,
                'updatedAt': review2At,
              },
              accountants.accA.idToken,
            ),
            200,
          );

          await reviewSyncService.refreshOnce();
          localReview = await db.expenseReviewDao.getByExpenseId(exp1.id);
          expect(localReview, isNotNull);
          expect(localReview!.status, ExpenseReviewStatusValues.approved);
          expect(localReview.localResubmitted, isFalse);
          expect(reviewRowToDomain(localReview).displayLabel, 'Aprovado');

          // 8. Accountant switch (A -> B).
          final switchedInfo = await linkService.linkAccountant(
            inviteCode: 'DEDUZ-B',
          );
          expect(switchedInfo.activeAccountantId, 'acc-b');
          expect(await db.expenseReviewDao.getByExpenseId(exp1.id), isNull);

          // Accountant A loses access immediately; Accountant B gains access.
          expect(
            (await harness.getFirestoreDocAsToken(
              'users/$clientUid/expenses/${exp1.id}',
              accountants.accA.idToken,
            )).$1,
            403,
          );
          expect(
            await harness.downloadStorageAsToken(
              'users/$clientUid/receipts/${rec1.id}.jpg',
              accountants.accA.idToken,
            ),
            403,
          );
          expect(
            (await harness.getFirestoreDocAsToken(
              'users/$clientUid/expenses/${exp1.id}',
              accountants.accB.idToken,
            )).$1,
            200,
          );
          expect(
            await harness.downloadStorageAsToken(
              'users/$clientUid/receipts/${rec1.id}.jpg',
              accountants.accB.idToken,
            ),
            200,
          );

          // Seat counters updated transactionally (acc-a: 0, acc-b: 1).
          final (_, accADocAfterSwitch) = await harness.getFirestoreDocAsToken(
            'accountants/acc-a',
            accountants.accA.idToken,
          );
          final (_, accBDocAfterSwitch) = await harness.getFirestoreDocAsToken(
            'accountants/acc-b',
            accountants.accB.idToken,
          );
          expect(accADocAfterSwitch!['activeClientsCount'], 0);
          expect(accBDocAfterSwitch!['activeClientsCount'], 1);

          final postSwitchFlush = await outboxSyncEngine.flush();
          expect(postSwitchFlush.failedCount, 0);
          expect(await db.expenseDao.getAll(), hasLength(3));

          // 9. Unlink (offline preservation + immediate access denial).
          await reviewSyncService.stopAndClearOnUnlink();
          await linkService.unlinkAccountant();

          expect(await linkService.isLinked(), isFalse);
          expect(await db.accountantLinkDao.getState(), isNull);
          expect(await db.syncOutboxDao.getAll(), isEmpty);
          expect(await db.expenseReviewDao.watchAllMap().first, isEmpty);

          // Accountant B immediately gets 403 on Firestore & Storage.
          expect(
            (await harness.getFirestoreDocAsToken(
              'users/$clientUid/expenses/${exp1.id}',
              accountants.accB.idToken,
            )).$1,
            403,
          );
          expect(
            await harness.downloadStorageAsToken(
              'users/$clientUid/receipts/${rec1.id}.jpg',
              accountants.accB.idToken,
            ),
            403,
          );
          final (_, accBDocAfterUnlink) = await harness.getFirestoreDocAsToken(
            'accountants/acc-b',
            accountants.accB.idToken,
          );
          expect(accBDocAfterUnlink!['activeClientsCount'], 0);

          // 100% of local taxpayer records and receipt files remain intact.
          expect(await db.expenseDao.getAll(), hasLength(3));
          expect(await db.dependentsDao.getAll(), hasLength(1));
          expect(await db.monthlyCheckinDao.getByYear(2026), hasLength(1));
          expect(imgFile1.existsSync(), isTrue);
          expect(pdfFile2.existsSync(), isTrue);
          expect(imgFile3.existsSync(), isTrue);

          // 10. Re-link + Cloud Account Deletion (deleteClientAccount).
          await linkService.linkAccountant(inviteCode: 'DEDUZ-B');
          final relinkFlush = await outboxSyncEngine.flush();
          expect(relinkFlush.failedCount, 0);
          expect(
            await harness.writeFirestoreDocAsToken(
              'users/$clientUid/reviews/${exp1.id}',
              {
                'accountantId': 'acc-b',
                'status': 'pending',
                'note': null,
                'suggestedCategory': null,
                'updatedAt': DateTime.utc(2026, 6, 2, 9),
              },
              accountants.accB.idToken,
            ),
            200,
          );

          await linkService.deleteCloudAccount();

          // Local link, outbox, reviews, and session cleared; local data kept.
          expect(authService.currentUser, isNull);
          expect(await db.accountantLinkDao.getState(), isNull);
          expect(await db.syncOutboxDao.getAll(), isEmpty);
          expect(await db.expenseReviewDao.watchAllMap().first, isEmpty);
          expect(await db.expenseDao.getAll(), hasLength(3));

          // Firestore user doc and all subcollections deleted (404 as owner).
          for (final deletedPath in [
            'users/$clientUid',
            'users/$clientUid/expenses/${exp1.id}',
            'users/$clientUid/expenses/${exp2.id}',
            'users/$clientUid/expenses/${exp3.id}',
            'users/$clientUid/receipts/${rec1.id}',
            'users/$clientUid/receipts/${rec2.id}',
            'users/$clientUid/receipts/${rec3.id}',
            'users/$clientUid/dependents/$depId',
            'users/$clientUid/monthly_checkins/2026-03',
            'users/$clientUid/reviews/${exp1.id}',
          ]) {
            final (status, _) = await harness.getFirestoreDocAsToken(
              deletedPath,
              'owner',
            );
            expect(status, 404, reason: 'Expected $deletedPath to be deleted');
          }

          // Storage receipt binaries deleted (404 as owner).
          for (final storagePath in [
            'users/$clientUid/receipts/${rec1.id}.jpg',
            'users/$clientUid/receipts/${rec2.id}.pdf',
            'users/$clientUid/receipts/${rec3.id}.jpg',
          ]) {
            expect(
              await harness.downloadStorageAsToken(storagePath, 'owner'),
              404,
              reason: 'Expected $storagePath to be deleted',
            );
          }

          // Accountant B seat count returned to 0 and Auth user deleted.
          final (_, accBDocAfterDelete) = await harness.getFirestoreDocAsToken(
            'accountants/acc-b',
            accountants.accB.idToken,
          );
          expect(accBDocAfterDelete!['activeClientsCount'], 0);
          expect(await harness.getAuthUserExists(clientUid), isFalse);
        },
      );

      test(
        'enforces Storage MIME/size rules, isolates oversized outbox files, '
        'syncs soft deletes, and reads cloud fiscal config',
        () async {
          await seedAccountantsAndInvites();
          await harness.seedFirestoreDoc('config/fiscalYears/years/2026', {
            'year': 2026,
            'educationCapInCents': 356150,
            'pgblRatePercent': 12.0,
            'dependentDeductionInCents': 227508,
            'simplifiedDiscountRatePercent': 20.0,
            'simplifiedDiscountCapInCents': 1675434,
            'isProvisional': true,
            'brackets': [
              {
                'upperLimitInCents': 2846720,
                'ratePercent': 0.0,
                'deductionInCents': 0,
              },
            ],
            'updatedAt': DateTime.utc(2026, 3),
          });

          final taxpayer = await authService.signInWithEmail(
            email: 'regras@deduzai.test',
            password: 'password123',
            createIfMissing: true,
          );
          final uid = taxpayer.uid;

          // Storage Rules reject non-image/non-PDF MIME and >10 MB images.
          expect(
            await harness.uploadStorageAsToken(
              storagePath: 'users/$uid/receipts/bad.txt',
              bytes: utf8.encode('not allowed'),
              mimeType: 'text/plain',
              idToken: authGateway.idToken,
            ),
            403,
          );
          expect(
            await harness.uploadStorageAsToken(
              storagePath: 'users/$uid/receipts/too_big.jpg',
              bytes: Uint8List(OutboxSyncEngine.maxImageBytes + 1),
              mimeType: 'image/jpeg',
              idToken: authGateway.idToken,
            ),
            403,
          );

          await linkService.linkAccountant(inviteCode: 'DEDUZ-B');

          // Read cloud fiscal-year config when linked.
          final configService = CloudFiscalYearConfigService(
            db.accountantLinkDao,
            syncCloudGateway,
          );
          final remoteConfig = await configService.refreshIfLinked(2026);
          expect(remoteConfig, isNotNull);
          expect(remoteConfig!.year, 2026);
          expect(remoteConfig.dependentDeductionInCents, 227508);

          // Oversized local receipt is isolated as failed_permanent while a
          // soft-deleted expense still syncs its deletedAt tombstone.
          final bigImage = File(p.join(tempDir.path, 'oversized.jpg'));
          final raf = bigImage.openSync(mode: FileMode.write);
          try {
            raf
              ..truncateSync(OutboxSyncEngine.maxImageBytes + 1)
              ..setPositionSync(0)
              ..writeByteSync(1);
          } finally {
            raf.closeSync();
          }

          await expenseService.createExpense(
            date: DateTime(2026, 5, 5),
            category: DeductionCategory.saude,
            amountInCents: 42000,
            description: 'Exame deletado',
            imagePath: bigImage.path,
          );
          final created = (await db.expenseDao.getAll()).single;
          await expenseService.deleteExpense(created.id);

          final flush = await outboxSyncEngine.flush();
          expect(flush.syncedCount, 1);
          expect(flush.failedCount, 1);

          final (expStatus, expRemote) = await harness.getFirestoreDocAsToken(
            'users/$uid/expenses/${created.id}',
            authGateway.idToken,
          );
          expect(expStatus, 200);
          expect(expRemote!['deletedAt'], isNotNull);

          final remainingOutbox = await db.syncOutboxDao.getAll();
          expect(remainingOutbox, hasLength(1));
          expect(
            remainingOutbox.single.status,
            SyncOutboxStatusValues.failedPermanent,
          );
        },
      );

      test(
        'streams live accountant reviews via watchReviews and clears cache '
        'cleanly on unlink',
        () async {
          final accountants = await seedAccountantsAndInvites();
          final taxpayer = await authService.signInWithEmail(
            email: 'stream@deduzai.test',
            password: 'password123',
            createIfMissing: true,
          );

          await linkService.linkAccountant(inviteCode: 'DEDUZ-A');
          await expenseService.createExpense(
            date: DateTime(2026, 6),
            category: DeductionCategory.educacao,
            amountInCents: 80000,
            description: 'Curso técnico',
          );
          final expense = (await db.expenseDao.getAll()).single;
          await outboxSyncEngine.flush();

          await reviewSyncService.startListening();

          expect(
            await harness.writeFirestoreDocAsToken(
              'users/${taxpayer.uid}/reviews/${expense.id}',
              {
                'accountantId': 'acc-a',
                'status': 'approved',
                'note': 'Tudo certo',
                'suggestedCategory': null,
                'updatedAt': DateTime.utc(2026, 6, 3, 12),
              },
              accountants.accA.idToken,
            ),
            200,
          );

          final reviewRow = await db.expenseReviewDao
              .watchByExpenseId(expense.id)
              .firstWhere((row) => row != null)
              .timeout(const Duration(seconds: 5));
          expect(reviewRow!.status, ExpenseReviewStatusValues.approved);
          expect(reviewRow.note, 'Tudo certo');

          await reviewSyncService.stopAndClearOnUnlink();
          await linkService.unlinkAccountant();

          expect(await db.expenseReviewDao.getByExpenseId(expense.id), isNull);
          expect(await db.expenseDao.getAll(), hasLength(1));
        },
      );

      test(
        'maps UNAUTHENTICATED callable error and recovers from '
        'auth_expired after sign-out and email re-authentication',
        () async {
          await seedAccountantsAndInvites();

          await expectLater(
            () => functionsGateway.linkAccountant(
              code: 'DEDUZ-A',
              consentVersion: AccountantLinkService.currentConsentVersion,
            ),
            throwsA(
              isA<AccountantLinkException>().having(
                (e) => e.reason,
                'reason',
                AccountantLinkErrorReason.unauthenticated,
              ),
            ),
          );

          await authService.signInWithEmail(
            email: 'reauth@deduzai.test',
            password: 'password123',
            createIfMissing: true,
          );
          await linkService.linkAccountant(inviteCode: 'DEDUZ-A');

          // Sign out to revoke token -> Firestore rules reject (403) ->
          // SyncAuthExpiredException marks link auth_expired and keeps item.
          await authService.signOut();
          await expenseService.createExpense(
            date: DateTime(2026, 7),
            category: DeductionCategory.saude,
            amountInCents: 15000,
            description: 'Consulta pendente de reauth',
          );
          expect(await db.syncOutboxDao.getAll(), hasLength(1));

          final expiredFlush = await outboxSyncEngine.flush();
          expect(expiredFlush.authExpired, isTrue);
          expect(expiredFlush.syncedCount, 0);
          expect((await linkService.getLinkInfo()).isAuthExpired, isTrue);
          expect(await db.syncOutboxDao.getAll(), hasLength(1));

          // Re-authenticate, restore link status, and flush cleanly.
          await authService.signInWithEmail(
            email: 'reauth@deduzai.test',
            password: 'password123',
          );
          await authService.reauthenticateWithEmail(
            email: 'reauth@deduzai.test',
            password: 'password123',
          );
          await linkService.markAuthRestored();

          final recoveredFlush = await outboxSyncEngine.flush();
          expect(recoveredFlush.authExpired, isFalse);
          expect(recoveredFlush.syncedCount, 1);
          expect(await db.syncOutboxDao.getAll(), isEmpty);
        },
      );
    },
  );
}
