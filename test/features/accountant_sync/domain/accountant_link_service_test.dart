import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/database/tables/accountant_link_state_table.dart';
import 'package:deduzai/core/database/tables/expense_reviews_table.dart';
import 'package:deduzai/core/database/tables/sync_outbox_table.dart';
import 'package:deduzai/features/accountant_sync/data/accountant_auth_service.dart';
import 'package:deduzai/features/accountant_sync/data/accountant_cloud_gateways.dart';
import 'package:deduzai/features/accountant_sync/domain/accountant_link_service.dart';
import 'package:deduzai/features/accountant_sync/domain/accountant_sync_exceptions.dart';
import 'package:deduzai/features/accountant_sync/domain/models/accountant_link_info.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockAccountantFunctionsGateway extends Mock
    implements AccountantFunctionsGateway {}

class _MockAccountantAuthGateway extends Mock
    implements AccountantAuthGateway {}

void main() {
  late AppDatabase db;
  late _MockAccountantFunctionsGateway functionsGateway;
  late _MockAccountantAuthGateway authGateway;
  late AccountantAuthService authService;
  late int defaultBackfillCalls;
  late AccountantLinkService service;

  const user = AuthenticatedCloudUser(
    uid: 'client-uid-1',
    email: 'taxpayer@example.com',
    displayName: 'Maria Silva',
  );

  final linkedAt = DateTime(2026, 4, 10, 14);
  final consentAcceptedAt = DateTime(2026, 4, 10, 13, 59);

  Future<void> seedLocalFiscalRecords() async {
    final now = DateTime(2026, 4, 5, 10);
    await db
        .into(db.dependents)
        .insert(
          DependentsCompanion.insert(
            id: 'dep-1',
            name: 'João Silva',
            relationship: 'FILHO',
            birthDate: DateTime(2018, 5, 12),
            createdAt: now,
          ),
        );
    await db
        .into(db.expenses)
        .insert(
          ExpensesCompanion.insert(
            id: 'exp-1',
            date: now,
            category: 'saude',
            amountInCents: 25000,
            description: 'Consulta médica',
            dependentId: const Value('dep-1'),
            createdAt: now,
          ),
        );
    await db
        .into(db.receipts)
        .insert(
          ReceiptsCompanion.insert(
            id: 'rec-1',
            expenseId: 'exp-1',
            localPath: 'receipt_exp_1.jpg',
            mimeType: const Value('image/jpeg'),
            tamanhoBytes: const Value(1024),
            createdAt: now,
          ),
        );
    await db.monthlyCheckinDao.upsertCheckin(
      year: 2026,
      month: 4,
      outcome: 'completed',
      now: now,
    );
  }

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    functionsGateway = _MockAccountantFunctionsGateway();
    authGateway = _MockAccountantAuthGateway();
    authService = AccountantAuthService(authGateway: authGateway);
    defaultBackfillCalls = 0;

    service = AccountantLinkService(
      linkDao: db.accountantLinkDao,
      outboxDao: db.syncOutboxDao,
      reviewDao: db.expenseReviewDao,
      functionsGateway: functionsGateway,
      authService: authService,
      onInitialBackfill: () async {
        defaultBackfillCalls++;
      },
    );
  });

  tearDown(() async {
    await db.close();
  });

  group('AccountantLinkService', () {
    test('normalizeInviteCode trims whitespace and uppercases', () {
      expect(
        AccountantLinkService.normalizeInviteCode('  deduz-silva \n'),
        'DEDUZ-SILVA',
      );
      expect(AccountantLinkService.normalizeInviteCode('   '), '');
    });

    test(
      'validateInviteCode normalizes and returns valid accountant',
      () async {
        const expected = ValidatedAccountantResult(
          accountantId: 'acc-silva',
          displayName: 'Silva Contabilidade',
          crc: 'CRC-SP 123456/O-0',
        );
        when(
          () => functionsGateway.validateInviteCode('DEDUZ-SILVA'),
        ).thenAnswer((_) async => expected);

        final result = await service.validateInviteCode(' deduz-silva ');

        expect(result, same(expected));
        verify(
          () => functionsGateway.validateInviteCode('DEDUZ-SILVA'),
        ).called(1);
      },
    );

    test(
      'validateInviteCode rejects empty code locally without network call',
      () async {
        await expectLater(
          () => service.validateInviteCode('   '),
          throwsA(
            isA<AccountantLinkException>().having(
              (e) => e.reason,
              'reason',
              AccountantLinkErrorReason.notFound,
            ),
          ),
        );

        verifyZeroInteractions(functionsGateway);
      },
    );

    for (final error in const [
      (
        AccountantLinkErrorReason.notFound,
        'Código de contador não encontrado.',
      ),
      (
        AccountantLinkErrorReason.inactivePlan,
        'Este contador não está com o plano ativo no momento.',
      ),
      (
        AccountantLinkErrorReason.capacityReached,
        'Este escritório atingiu o limite de clientes no momento.',
      ),
    ]) {
      test(
        'validateInviteCode propagates ${error.$1.name} without altering DB',
        () async {
          when(
            () => functionsGateway.validateInviteCode('DEDUZ-ERR'),
          ).thenThrow(
            AccountantLinkException(reason: error.$1, userMessage: error.$2),
          );

          await expectLater(
            () => service.validateInviteCode('DEDUZ-ERR'),
            throwsA(
              isA<AccountantLinkException>().having(
                (e) => e.reason,
                'reason',
                error.$1,
              ),
            ),
          );

          expect(await db.accountantLinkDao.getState(), isNull);
          expect(await service.isLinked(), isFalse);
        },
      );
    }

    test(
      'linkAccountant fails with unauthenticated when currentUser is null',
      () async {
        when(() => authGateway.currentUser).thenReturn(null);

        await expectLater(
          () => service.linkAccountant(inviteCode: 'DEDUZ-SILVA'),
          throwsA(
            isA<AccountantLinkException>().having(
              (e) => e.reason,
              'reason',
              AccountantLinkErrorReason.unauthenticated,
            ),
          ),
        );

        verifyZeroInteractions(functionsGateway);
        expect(await db.accountantLinkDao.getState(), isNull);
        expect(defaultBackfillCalls, 0);
      },
    );

    test(
      'linkAccountant persists AccountantLinkState and triggers backfill',
      () async {
        when(() => authGateway.currentUser).thenReturn(user);
        when(
          () => functionsGateway.linkAccountant(
            code: 'DEDUZ-SILVA',
            consentVersion: AccountantLinkService.currentConsentVersion,
          ),
        ).thenAnswer(
          (_) async => LinkAccountantResult(
            activeAccountantId: 'acc-silva',
            displayName: 'Silva Contabilidade',
            crc: 'CRC-SP 123456/O-0',
            consentVersion: AccountantLinkService.currentConsentVersion,
            linkedAt: linkedAt,
            consentAcceptedAt: consentAcceptedAt,
          ),
        );

        var linkedInsideCallback = false;
        service = AccountantLinkService(
          linkDao: db.accountantLinkDao,
          outboxDao: db.syncOutboxDao,
          reviewDao: db.expenseReviewDao,
          functionsGateway: functionsGateway,
          authService: authService,
          onInitialBackfill: () async {
            defaultBackfillCalls++;
            linkedInsideCallback = await db.accountantLinkDao.isLinked();
          },
        );

        final info = await service.linkAccountant(inviteCode: ' deduz-silva ');

        expect(defaultBackfillCalls, 1);
        expect(linkedInsideCallback, isTrue);
        expect(info.isLinked, isTrue);
        expect(info.status, AccountantLinkStatus.linked);
        expect(info.clientUid, 'client-uid-1');
        expect(info.activeAccountantId, 'acc-silva');
        expect(info.accountantName, 'Silva Contabilidade');
        expect(info.accountantCrc, 'CRC-SP 123456/O-0');
        expect(info.inviteCode, 'DEDUZ-SILVA');
        expect(
          info.consentVersion,
          AccountantLinkService.currentConsentVersion,
        );
        expect(info.consentAcceptedAt, consentAcceptedAt);
        expect(info.linkedAt, linkedAt);

        final persisted = await db.accountantLinkDao.getState();
        expect(persisted, isNotNull);
        expect(persisted!.activeAccountantId, 'acc-silva');
        expect(persisted.status, AccountantLinkStatusValues.linked);
      },
    );

    test(
      'linkAccountant invokes per-call onBackfill override when provided',
      () async {
        when(() => authGateway.currentUser).thenReturn(user);
        when(
          () => functionsGateway.linkAccountant(
            code: 'DEDUZ-SILVA',
            consentVersion: '2026-01',
          ),
        ).thenAnswer(
          (_) async => LinkAccountantResult(
            activeAccountantId: 'acc-silva',
            displayName: 'Silva Contabilidade',
            crc: 'CRC-SP 123456/O-0',
            consentVersion: '2026-01',
            linkedAt: linkedAt,
            consentAcceptedAt: consentAcceptedAt,
          ),
        );

        var customCalls = 0;
        await service.linkAccountant(
          inviteCode: 'DEDUZ-SILVA',
          onBackfill: () async {
            customCalls++;
          },
        );

        expect(customCalls, 1);
        expect(defaultBackfillCalls, 0);
      },
    );

    test(
      'linkAccountant does not modify local state when backend rejects '
      'capacity or plan',
      () async {
        when(() => authGateway.currentUser).thenReturn(user);
        when(
          () => functionsGateway.linkAccountant(
            code: 'DEDUZ-FULL',
            consentVersion: AccountantLinkService.currentConsentVersion,
          ),
        ).thenThrow(
          const AccountantLinkException(
            reason: AccountantLinkErrorReason.capacityReached,
            userMessage: 'Este escritório atingiu o limite de clientes.',
          ),
        );

        await expectLater(
          () => service.linkAccountant(inviteCode: 'DEDUZ-FULL'),
          throwsA(
            isA<AccountantLinkException>().having(
              (e) => e.reason,
              'reason',
              AccountantLinkErrorReason.capacityReached,
            ),
          ),
        );

        expect(await db.accountantLinkDao.getState(), isNull);
        expect(defaultBackfillCalls, 0);
      },
    );

    test(
      'switching Accountant A to Accountant B clears prior reviews, resets '
      'in-flight outbox items, and preserves local expenses and receipts',
      () async {
        await seedLocalFiscalRecords();
        when(() => authGateway.currentUser).thenReturn(user);

        // Seed existing link to Accountant A, review from A, and outbox rows.
        await db.accountantLinkDao.upsertState(
          AccountantLinkStateCompanion(
            id: const Value(1),
            clientUid: const Value('client-uid-1'),
            activeAccountantId: const Value('acc-a'),
            accountantName: const Value('Escritório A'),
            accountantCrc: const Value('CRC-SP 111111/O-1'),
            inviteCode: const Value('DEDUZ-A'),
            consentVersion: const Value('2026-01'),
            consentAcceptedAt: Value(consentAcceptedAt),
            linkedAt: Value(linkedAt),
            lastSyncedAt: Value(linkedAt),
            status: const Value(AccountantLinkStatusValues.linked),
          ),
        );
        await db.expenseReviewDao.upsertReview(
          expenseId: 'exp-1',
          accountantId: 'acc-a',
          status: ExpenseReviewStatusValues.needsFix,
          note: 'Falta CNPJ',
          reviewedAt: linkedAt,
        );
        final outboxId = await db.syncOutboxDao.enqueueCoalesced(
          entityType: 'expense',
          entityId: 'exp-1',
          operation: 'upsert',
          payloadJson: '{"id":"exp-1"}',
          now: linkedAt,
        );
        await db.syncOutboxDao.claimNextBatch(limit: 1, now: linkedAt);

        final switchTime = DateTime(2026, 4, 15, 9, 30);
        when(
          () => functionsGateway.linkAccountant(
            code: 'DEDUZ-B',
            consentVersion: AccountantLinkService.currentConsentVersion,
          ),
        ).thenAnswer(
          (_) async => LinkAccountantResult(
            activeAccountantId: 'acc-b',
            displayName: 'Escritório B',
            crc: 'CRC-RJ 222222/O-2',
            consentVersion: AccountantLinkService.currentConsentVersion,
            linkedAt: switchTime,
            consentAcceptedAt: switchTime,
          ),
        );

        final updated = await service.linkAccountant(inviteCode: 'DEDUZ-B');

        expect(updated.activeAccountantId, 'acc-b');
        expect(updated.accountantName, 'Escritório B');
        expect(updated.inviteCode, 'DEDUZ-B');
        expect(updated.lastSyncedAt, isNull);
        expect(updated.isLinked, isTrue);

        // Prior Accountant A reviews are cleared.
        expect(await db.expenseReviewDao.getByExpenseId('exp-1'), isNull);

        // In-flight outbox row is safely reset to pending.
        final outboxRows = await db.syncOutboxDao.getAll();
        expect(outboxRows, hasLength(1));
        expect(outboxRows.single.id, outboxId);
        expect(outboxRows.single.status, SyncOutboxStatusValues.pending);

        // Local fiscal records remain 100% intact.
        expect(await db.expenseDao.getAll(), hasLength(1));
        expect(await db.receiptDao.findById('rec-1'), isNotNull);
        expect(await db.dependentsDao.getAll(), hasLength(1));
        expect(await db.monthlyCheckinDao.getByYear(2026), hasLength(1));
      },
    );

    test(
      'unlinkAccountant clears link, outbox, and reviews while preserving '
      '100% of local expenses, receipts, dependents, and check-ins',
      () async {
        await seedLocalFiscalRecords();
        await db.accountantLinkDao.upsertState(
          AccountantLinkStateCompanion(
            id: const Value(1),
            clientUid: const Value('client-uid-1'),
            activeAccountantId: const Value('acc-a'),
            accountantName: const Value('Escritório A'),
            status: const Value(AccountantLinkStatusValues.linked),
            linkedAt: Value(linkedAt),
          ),
        );
        await db.expenseReviewDao.upsertReview(
          expenseId: 'exp-1',
          accountantId: 'acc-a',
          status: ExpenseReviewStatusValues.approved,
          reviewedAt: linkedAt,
        );
        await db.syncOutboxDao.enqueueCoalesced(
          entityType: 'expense',
          entityId: 'exp-1',
          operation: 'upsert',
          payloadJson: '{}',
          now: linkedAt,
        );

        when(
          () => functionsGateway.unlinkAccountant(),
        ).thenAnswer((_) async {});

        await service.unlinkAccountant();

        verify(() => functionsGateway.unlinkAccountant()).called(1);
        expect(await db.accountantLinkDao.getState(), isNull);
        expect(await service.isLinked(), isFalse);
        expect(await service.getLinkInfo(), const AccountantLinkInfo());
        expect(await db.syncOutboxDao.getAll(), isEmpty);
        expect(await db.expenseReviewDao.getByExpenseId('exp-1'), isNull);

        // 100% of local taxpayer records remain offline.
        expect(await db.expenseDao.getAll(), hasLength(1));
        expect(await db.receiptDao.findById('rec-1'), isNotNull);
        expect(await db.dependentsDao.getAll(), hasLength(1));
        expect(await db.monthlyCheckinDao.getByYear(2026), hasLength(1));
      },
    );

    test(
      'unlinkAccountant leaves local state untouched if cloud call fails',
      () async {
        await db.accountantLinkDao.upsertState(
          const AccountantLinkStateCompanion(
            id: Value(1),
            clientUid: Value('client-uid-1'),
            activeAccountantId: Value('acc-a'),
            status: Value(AccountantLinkStatusValues.linked),
          ),
        );
        await db.syncOutboxDao.enqueueCoalesced(
          entityType: 'expense',
          entityId: 'exp-1',
          operation: 'upsert',
          payloadJson: '{}',
          now: linkedAt,
        );
        when(() => functionsGateway.unlinkAccountant()).thenThrow(
          const AccountantLinkException(
            reason: AccountantLinkErrorReason.network,
            userMessage: 'Sem conexão.',
          ),
        );

        await expectLater(
          service.unlinkAccountant,
          throwsA(isA<AccountantLinkException>()),
        );

        expect(await service.isLinked(), isTrue);
        expect(await db.syncOutboxDao.getAll(), hasLength(1));
      },
    );

    test(
      'deleteCloudAccount clears link/outbox/reviews and signs out '
      'best-effort',
      () async {
        await seedLocalFiscalRecords();
        await db.accountantLinkDao.upsertState(
          const AccountantLinkStateCompanion(
            id: Value(1),
            clientUid: Value('client-uid-1'),
            activeAccountantId: Value('acc-a'),
            status: Value(AccountantLinkStatusValues.linked),
          ),
        );
        await db.expenseReviewDao.upsertReview(
          expenseId: 'exp-1',
          accountantId: 'acc-a',
          status: ExpenseReviewStatusValues.approved,
          reviewedAt: linkedAt,
        );
        await db.syncOutboxDao.enqueueCoalesced(
          entityType: 'expense',
          entityId: 'exp-1',
          operation: 'upsert',
          payloadJson: '{}',
          now: linkedAt,
        );

        when(
          () => functionsGateway.deleteClientAccount(),
        ).thenAnswer((_) async {});
        when(
          () => authGateway.signOut(),
        ).thenThrow(Exception('user already deleted'));

        await service.deleteCloudAccount();

        verify(() => functionsGateway.deleteClientAccount()).called(1);
        verify(() => authGateway.signOut()).called(1);
        expect(await db.accountantLinkDao.getState(), isNull);
        expect(await db.syncOutboxDao.getAll(), isEmpty);
        expect(await db.expenseReviewDao.getByExpenseId('exp-1'), isNull);
        // Local fiscal records remain untouched unless user wipes locally.
        expect(await db.expenseDao.getAll(), hasLength(1));
      },
    );

    test(
      'deleteCloudAccount propagates RequiresRecentLoginException without '
      'wiping local link or signing out',
      () async {
        await db.accountantLinkDao.upsertState(
          const AccountantLinkStateCompanion(
            id: Value(1),
            clientUid: Value('client-uid-1'),
            activeAccountantId: Value('acc-a'),
            status: Value(AccountantLinkStatusValues.linked),
          ),
        );
        await db.syncOutboxDao.enqueueCoalesced(
          entityType: 'expense',
          entityId: 'exp-1',
          operation: 'upsert',
          payloadJson: '{}',
          now: linkedAt,
        );
        await db.expenseReviewDao.upsertReview(
          expenseId: 'exp-1',
          accountantId: 'acc-a',
          status: ExpenseReviewStatusValues.pending,
          reviewedAt: linkedAt,
        );

        when(
          () => functionsGateway.deleteClientAccount(),
        ).thenThrow(const RequiresRecentLoginException());

        await expectLater(
          service.deleteCloudAccount,
          throwsA(isA<RequiresRecentLoginException>()),
        );

        verifyNever(() => authGateway.signOut());
        expect(await service.isLinked(), isTrue);
        expect(await db.syncOutboxDao.getAll(), hasLength(1));
        expect(await db.expenseReviewDao.getByExpenseId('exp-1'), isNotNull);
      },
    );

    test(
      'markAuthExpired and markAuthRestored toggle status while keeping '
      'outbox intact',
      () async {
        await db.accountantLinkDao.upsertState(
          const AccountantLinkStateCompanion(
            id: Value(1),
            clientUid: Value('client-uid-1'),
            activeAccountantId: Value('acc-a'),
            status: Value(AccountantLinkStatusValues.linked),
          ),
        );
        await db.syncOutboxDao.enqueueCoalesced(
          entityType: 'expense',
          entityId: 'exp-1',
          operation: 'upsert',
          payloadJson: '{}',
          now: linkedAt,
        );

        await service.markAuthExpired();
        var info = await service.getLinkInfo();
        expect(info.isAuthExpired, isTrue);
        expect(info.isLinked, isFalse);
        expect(info.activeAccountantId, 'acc-a');
        expect(await db.syncOutboxDao.getAll(), hasLength(1));

        await service.markAuthRestored();
        info = await service.getLinkInfo();
        expect(info.isAuthExpired, isFalse);
        expect(info.isLinked, isTrue);
      },
    );

    test(
      'markAuthExpired and markAuthRestored are no-ops when unlinked',
      () async {
        await service.markAuthExpired();
        expect(await db.accountantLinkDao.getState(), isNull);

        await db.accountantLinkDao.upsertState(
          const AccountantLinkStateCompanion(
            id: Value(1),
            clientUid: Value('client-uid-1'),
            status: Value(AccountantLinkStatusValues.unlinked),
          ),
        );
        await service.markAuthRestored();
        final info = await service.getLinkInfo();
        expect(info.isLinked, isFalse);
        expect(info.status, AccountantLinkStatus.unlinked);
      },
    );

    test('watchLinkInfo emits link transitions reactively', () async {
      final emitted = <AccountantLinkInfo>[];
      final sub = service.watchLinkInfo().listen(emitted.add);
      addTearDown(sub.cancel);

      await pumpEventQueue();
      expect(emitted.last.status, AccountantLinkStatus.unlinked);

      when(() => authGateway.currentUser).thenReturn(user);
      when(
        () => functionsGateway.linkAccountant(
          code: 'DEDUZ-SILVA',
          consentVersion: '2026-01',
        ),
      ).thenAnswer(
        (_) async => LinkAccountantResult(
          activeAccountantId: 'acc-silva',
          displayName: 'Silva Contabilidade',
          crc: 'CRC-SP 123456/O-0',
          consentVersion: '2026-01',
          linkedAt: linkedAt,
          consentAcceptedAt: consentAcceptedAt,
        ),
      );

      await service.linkAccountant(inviteCode: 'DEDUZ-SILVA');
      await pumpEventQueue();
      expect(emitted.last.isLinked, isTrue);
      expect(emitted.last.activeAccountantId, 'acc-silva');

      when(() => functionsGateway.unlinkAccountant()).thenAnswer((_) async {});
      await service.unlinkAccountant();
      await pumpEventQueue();
      expect(emitted.last.isLinked, isFalse);
      expect(emitted.last.status, AccountantLinkStatus.unlinked);
    });
  });
}
