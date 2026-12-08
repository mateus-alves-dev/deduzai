import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/database/daos/accountant_link_dao.dart';
import 'package:deduzai/core/database/tables/accountant_link_state_table.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late AccountantLinkDao dao;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    dao = db.accountantLinkDao;
  });

  tearDown(() async {
    await db.close();
  });

  group('AccountantLinkDao', () {
    test('returns null state and isLinked false initially', () async {
      expect(await dao.getState(), isNull);
      expect(await dao.isLinked(), isFalse);
      expect(await dao.watchState().first, isNull);
    });

    test(
      'upsertState always enforces id == 1 and updates single row',
      () async {
        final linkedAt = DateTime(2026, 3, 1, 12);
        final consentAt = DateTime(2026, 3, 1, 11, 59);

        await dao.upsertState(
          AccountantLinkStateCompanion.insert(
            id: const Value(99),
            clientUid: const Value('uid-1'),
            activeAccountantId: const Value('acc-1'),
            accountantName: const Value('Silva Contabilidade'),
            accountantCrc: const Value('CRC-SP 123456/O-0'),
            inviteCode: const Value('DEDUZ-SILVA'),
            consentVersion: const Value('2026-01'),
            consentAcceptedAt: Value(consentAt),
            linkedAt: Value(linkedAt),
            status: const Value(AccountantLinkStatusValues.linked),
          ),
        );

        final first = await dao.getState();
        expect(first, isNotNull);
        expect(first!.id, 1);
        expect(first.clientUid, 'uid-1');
        expect(first.activeAccountantId, 'acc-1');
        expect(first.accountantName, 'Silva Contabilidade');
        expect(first.accountantCrc, 'CRC-SP 123456/O-0');
        expect(first.inviteCode, 'DEDUZ-SILVA');
        expect(first.consentVersion, '2026-01');
        expect(first.consentAcceptedAt, consentAt);
        expect(first.linkedAt, linkedAt);
        expect(first.status, AccountantLinkStatusValues.linked);
        expect(await dao.isLinked(), isTrue);

        // Update active accountant without duplicating rows.
        await dao.upsertState(
          const AccountantLinkStateCompanion(
            activeAccountantId: Value('acc-2'),
            accountantName: Value('Costa Contábil'),
            inviteCode: Value('DEDUZ-COSTA'),
          ),
        );

        final updated = await dao.getState();
        expect(updated!.id, 1);
        expect(updated.clientUid, 'uid-1');
        expect(updated.activeAccountantId, 'acc-2');
        expect(updated.accountantName, 'Costa Contábil');
        expect(updated.inviteCode, 'DEDUZ-COSTA');
        expect(updated.status, AccountantLinkStatusValues.linked);

        final rows = await db.select(db.accountantLinkState).get();
        expect(rows, hasLength(1));
      },
    );

    test(
      'isLinked requires status == linked and non-null activeAccountantId',
      () async {
        await dao.upsertState(
          const AccountantLinkStateCompanion(
            clientUid: Value('uid-1'),
            status: Value(AccountantLinkStatusValues.linked),
          ),
        );
        expect(await dao.isLinked(), isFalse);

        await dao.upsertState(
          const AccountantLinkStateCompanion(
            activeAccountantId: Value('acc-1'),
            status: Value(AccountantLinkStatusValues.linking),
          ),
        );
        expect(await dao.isLinked(), isFalse);

        await dao.updateStatus(AccountantLinkStatusValues.authExpired);
        expect(await dao.isLinked(), isFalse);

        await dao.updateStatus(AccountantLinkStatusValues.linked);
        expect(await dao.isLinked(), isTrue);
      },
    );

    test(
      'updateStatus and updateLastSyncedAt preserve other columns',
      () async {
        final syncedAt = DateTime(2026, 3, 2, 9, 30);
        await dao.upsertState(
          const AccountantLinkStateCompanion(
            clientUid: Value('uid-1'),
            activeAccountantId: Value('acc-1'),
            accountantName: Value('Silva'),
            status: Value(AccountantLinkStatusValues.linked),
          ),
        );

        await dao.updateStatus(AccountantLinkStatusValues.authExpired);
        await dao.updateLastSyncedAt(syncedAt);

        final state = await dao.getState();
        expect(state!.status, AccountantLinkStatusValues.authExpired);
        expect(state.lastSyncedAt, syncedAt);
        expect(state.clientUid, 'uid-1');
        expect(state.activeAccountantId, 'acc-1');
        expect(state.accountantName, 'Silva');
      },
    );

    test(
      'watchState emits reactive transitions and clear deletes state',
      () async {
        final emissions = <AccountantLinkStateRow?>[];
        final sub = dao.watchState().listen(emissions.add);
        addTearDown(sub.cancel);

        await pumpEventQueue();
        expect(emissions.last, isNull);

        await dao.upsertState(
          const AccountantLinkStateCompanion(
            clientUid: Value('uid-1'),
            activeAccountantId: Value('acc-1'),
            status: Value(AccountantLinkStatusValues.linked),
          ),
        );
        await pumpEventQueue();
        expect(emissions.last?.activeAccountantId, 'acc-1');
        expect(emissions.last?.status, AccountantLinkStatusValues.linked);

        await dao.clear();
        await pumpEventQueue();
        expect(emissions.last, isNull);
        expect(await dao.getState(), isNull);
        expect(await dao.isLinked(), isFalse);
      },
    );
  });
}
