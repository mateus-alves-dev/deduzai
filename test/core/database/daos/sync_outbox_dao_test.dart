import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/database/daos/sync_outbox_dao.dart';
import 'package:deduzai/core/database/tables/sync_outbox_table.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late SyncOutboxDao dao;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    dao = db.syncOutboxDao;
  });

  tearDown(() async {
    await db.close();
  });

  group('SyncOutboxDao', () {
    test(
      'enqueueCoalesced supersedes pending and failed_permanent rows',
      () async {
        final t0 = DateTime(2026, 4, 1, 10);
        final t1 = t0.add(const Duration(seconds: 1));
        final t2 = t0.add(const Duration(seconds: 2));
        final t3 = t0.add(const Duration(seconds: 3));

        final id1 = await dao.enqueueCoalesced(
          entityType: 'expense',
          entityId: 'exp-1',
          operation: 'upsert',
          payloadJson: '{"v":1}',
          now: t0,
        );
        final id2 = await dao.enqueueCoalesced(
          entityType: 'expense',
          entityId: 'exp-1',
          operation: 'delete',
          payloadJson: '{"v":2}',
          now: t1,
        );
        // Different entityId stays separate.
        final otherId = await dao.enqueueCoalesced(
          entityType: 'expense',
          entityId: 'exp-2',
          operation: 'upsert',
          payloadJson: '{"v":1}',
          now: t1,
        );
        // Same entityId with different entityType stays separate.
        final receiptId = await dao.enqueueCoalesced(
          entityType: 'receipt',
          entityId: 'exp-1',
          operation: 'upsert',
          payloadJson: '{"r":1}',
          now: t1,
        );

        expect(id2, isNot(id1));
        var rows = await dao.getAll();
        expect(rows, hasLength(3));
        final exp1Row = rows.firstWhere((r) => r.id == id2);
        expect(exp1Row.operation, 'delete');
        expect(exp1Row.payloadJson, '{"v":2}');
        expect(exp1Row.status, SyncOutboxStatusValues.pending);
        expect(exp1Row.attemptCount, 0);

        // Coalescing also replaces failed_permanent rows for the same entity.
        await dao.markPermanentFailure(
          id: otherId,
          error: 'oversized',
          now: t2,
        );
        final replacedFailedId = await dao.enqueueCoalesced(
          entityType: 'expense',
          entityId: 'exp-2',
          operation: 'upsert',
          payloadJson: '{"v":2}',
          now: t3,
        );

        rows = await dao.getAll();
        expect(
          rows.map((r) => r.id).toSet(),
          {id2, receiptId, replacedFailedId},
        );
        final replaced = rows.firstWhere((r) => r.id == replacedFailedId);
        expect(replaced.status, SyncOutboxStatusValues.pending);
        expect(replaced.lastError, isNull);
        expect(replaced.attemptCount, 0);
      },
    );

    test('enqueueCoalesced preserves existing in_flight row for same entity',
        () async {
      final t0 = DateTime(2026, 4, 1, 10);
      final t1 = t0.add(const Duration(seconds: 1));
      final t2 = t0.add(const Duration(seconds: 2));

      final firstId = await dao.enqueueCoalesced(
        entityType: 'expense',
        entityId: 'exp-1',
        operation: 'upsert',
        payloadJson: '{"v":1}',
        now: t0,
      );
      final claimed = await dao.claimNextBatch(limit: 5, now: t1);
      expect(claimed.map((r) => r.id), [firstId]);
      expect(claimed.single.status, SyncOutboxStatusValues.inFlight);

      // Edit arrives while firstId is uploading in_flight.
      final secondId = await dao.enqueueCoalesced(
        entityType: 'expense',
        entityId: 'exp-1',
        operation: 'upsert',
        payloadJson: '{"v":2}',
        now: t2,
      );

      final all = await dao.getAll();
      expect(all, hasLength(2));
      expect(
        all.firstWhere((r) => r.id == firstId).status,
        SyncOutboxStatusValues.inFlight,
      );
      expect(
        all.firstWhere((r) => r.id == secondId).status,
        SyncOutboxStatusValues.pending,
      );

      // Completing firstId leaves secondId queued for next upload.
      await dao.markCompleted(firstId);
      final remaining = await dao.getAll();
      expect(remaining.map((r) => r.id), [secondId]);
    });

    test(
      'getReadyPending and claimNextBatch respect limit, order, and retryAt',
      () async {
        final t0 = DateTime(2026, 4, 1, 10);
        final t1 = t0.add(const Duration(seconds: 1));
        final t2 = t0.add(const Duration(seconds: 2));
        final tFuture = t0.add(const Duration(minutes: 5));

        final idA = await dao.enqueueCoalesced(
          entityType: 'expense',
          entityId: 'e-a',
          operation: 'upsert',
          payloadJson: '{}',
          now: t0,
        );
        final idB = await dao.enqueueCoalesced(
          entityType: 'expense',
          entityId: 'e-b',
          operation: 'upsert',
          payloadJson: '{}',
          now: t1,
        );
        final idC = await dao.enqueueCoalesced(
          entityType: 'expense',
          entityId: 'e-c',
          operation: 'upsert',
          payloadJson: '{}',
          now: t2,
        );

        // Defer idA until tFuture.
        await dao.markRetry(
          id: idA,
          attemptCount: 1,
          nextRetryAt: tFuture,
          error: 'timeout',
          now: t2,
        );

        final ready = await dao.getReadyPending(limit: 10, now: t2);
        expect(ready.map((r) => r.id), [idB, idC]);

        // Claim batch of 1 -> gets idB only.
        final batch1 = await dao.claimNextBatch(limit: 1, now: t2);
        expect(batch1.map((r) => r.id), [idB]);
        expect(batch1.single.status, SyncOutboxStatusValues.inFlight);

        // Next claim at t2 gets idC.
        final batch2 = await dao.claimNextBatch(limit: 5, now: t2);
        expect(batch2.map((r) => r.id), [idC]);

        // At tFuture, deferred idA becomes ready and claimable.
        final batch3 = await dao.claimNextBatch(limit: 5, now: tFuture);
        expect(batch3.map((r) => r.id), [idA]);
        expect(batch3.single.attemptCount, 1);
        expect(batch3.single.lastError, 'timeout');
      },
    );

    test(
      'resetStuckInFlight restores only in_flight rows back to pending',
      () async {
        final t0 = DateTime(2026, 4, 1, 10);
        final t1 = t0.add(const Duration(seconds: 1));
        final t2 = t0.add(const Duration(seconds: 2));

        final inFlightId = await dao.enqueueCoalesced(
          entityType: 'expense',
          entityId: 'e-1',
          operation: 'upsert',
          payloadJson: '{}',
          now: t0,
        );
        final permanentId = await dao.enqueueCoalesced(
          entityType: 'receipt',
          entityId: 'r-1',
          operation: 'upsert',
          payloadJson: '{}',
          now: t1,
        );

        await dao.claimNextBatch(limit: 1, now: t1);
        await dao.markPermanentFailure(
          id: permanentId,
          error: 'too_large',
          now: t1,
        );
        final pendingId = await dao.enqueueCoalesced(
          entityType: 'dependent',
          entityId: 'd-1',
          operation: 'upsert',
          payloadJson: '{}',
          now: t2,
        );

        final resetCount = await dao.resetStuckInFlight(now: t2);
        expect(resetCount, 1);

        final all = await dao.getAll();
        expect(
          all.firstWhere((r) => r.id == inFlightId).status,
          SyncOutboxStatusValues.pending,
        );
        expect(
          all.firstWhere((r) => r.id == pendingId).status,
          SyncOutboxStatusValues.pending,
        );
        expect(
          all.firstWhere((r) => r.id == permanentId).status,
          SyncOutboxStatusValues.failedPermanent,
        );
      },
    );

    test(
      'watchPendingCount, watchFailedPermanent, and clearAll emit accurately',
      () async {
        final t0 = DateTime(2026, 4, 1, 10);
        final t1 = t0.add(const Duration(seconds: 1));

        final pendingCounts = <int>[];
        final failedLists = <List<SyncOutboxRow>>[];
        final subPending = dao.watchPendingCount().listen(pendingCounts.add);
        final subFailed = dao.watchFailedPermanent().listen(failedLists.add);
        addTearDown(subPending.cancel);
        addTearDown(subFailed.cancel);

        await pumpEventQueue();
        expect(pendingCounts.last, 0);
        expect(failedLists.last, isEmpty);

        final id1 = await dao.enqueueCoalesced(
          entityType: 'expense',
          entityId: 'e-1',
          operation: 'upsert',
          payloadJson: '{}',
          now: t0,
        );
        final id2 = await dao.enqueueCoalesced(
          entityType: 'receipt',
          entityId: 'r-1',
          operation: 'upsert',
          payloadJson: '{}',
          now: t1,
        );
        await pumpEventQueue();
        expect(pendingCounts.last, 2);

        // Claiming keeps item counted as active until completed or failed.
        await dao.claimNextBatch(limit: 1, now: t1);
        await pumpEventQueue();
        expect(pendingCounts.last, 2);

        await dao.markPermanentFailure(id: id1, error: 'too_large', now: t1);
        await pumpEventQueue();
        expect(pendingCounts.last, 1);
        expect(failedLists.last.map((r) => r.id), [id1]);

        await dao.markCompleted(id2);
        await pumpEventQueue();
        expect(pendingCounts.last, 0);

        await dao.clearAll();
        await pumpEventQueue();
        expect(await dao.getAll(), isEmpty);
        expect(failedLists.last, isEmpty);
      },
    );
  });
}
