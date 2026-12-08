import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/database/tables/sync_outbox_table.dart';
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

part 'sync_outbox_dao.g.dart';

@DriftAccessor(tables: [SyncOutbox])
class SyncOutboxDao extends DatabaseAccessor<AppDatabase>
    with _$SyncOutboxDaoMixin {
  SyncOutboxDao(super.attachedDatabase);

  static const _uuid = Uuid();

  Future<String> enqueueCoalesced({
    required String entityType,
    required String entityId,
    required String operation,
    required String payloadJson,
    DateTime? now,
  }) {
    final timestamp = now ?? DateTime.now();
    final id = _uuid.v4();

    return transaction(() async {
      await (delete(syncOutbox)
            ..where(
              (t) =>
                  t.entityType.equals(entityType) &
                  t.entityId.equals(entityId) &
                  t.status.isIn([
                    SyncOutboxStatusValues.pending,
                    SyncOutboxStatusValues.failedPermanent,
                  ]),
            ))
          .go();

      await into(syncOutbox).insert(
        SyncOutboxCompanion.insert(
          id: id,
          entityType: entityType,
          entityId: entityId,
          operation: operation,
          payloadJson: payloadJson,
          status: const Value(SyncOutboxStatusValues.pending),
          createdAt: timestamp,
          updatedAt: timestamp,
        ),
      );

      return id;
    });
  }

  Future<List<SyncOutboxRow>> getReadyPending({
    required int limit,
    required DateTime now,
  }) async {
    if (limit <= 0) return <SyncOutboxRow>[];
    return (select(syncOutbox)
          ..where(
            (t) =>
                t.status.equals(SyncOutboxStatusValues.pending) &
                (t.nextRetryAt.isNull() |
                    t.nextRetryAt.isSmallerOrEqualValue(now)),
          )
          ..orderBy([
            (t) => OrderingTerm.asc(t.createdAt),
            (t) => OrderingTerm.asc(t.id),
          ])
          ..limit(limit))
        .get();
  }

  Future<List<SyncOutboxRow>> claimNextBatch({
    required int limit,
    required DateTime now,
  }) {
    return transaction(() async {
      final rows = await getReadyPending(limit: limit, now: now);
      if (rows.isEmpty) return <SyncOutboxRow>[];

      final ids = rows.map((r) => r.id).toList();
      await (update(syncOutbox)..where((t) => t.id.isIn(ids))).write(
        SyncOutboxCompanion(
          status: const Value(SyncOutboxStatusValues.inFlight),
          updatedAt: Value(now),
        ),
      );

      return (select(syncOutbox)
            ..where((t) => t.id.isIn(ids))
            ..orderBy([
              (t) => OrderingTerm.asc(t.createdAt),
              (t) => OrderingTerm.asc(t.id),
            ]))
          .get();
    });
  }

  Future<void> markCompleted(String id) =>
      (delete(syncOutbox)..where((t) => t.id.equals(id))).go();

  Future<void> markRetry({
    required String id,
    required int attemptCount,
    required DateTime nextRetryAt,
    required String error,
    DateTime? now,
  }) =>
      (update(syncOutbox)..where((t) => t.id.equals(id))).write(
        SyncOutboxCompanion(
          status: const Value(SyncOutboxStatusValues.pending),
          attemptCount: Value(attemptCount),
          nextRetryAt: Value(nextRetryAt),
          lastError: Value(error),
          updatedAt: Value(now ?? DateTime.now()),
        ),
      );

  Future<void> markPermanentFailure({
    required String id,
    required String error,
    DateTime? now,
  }) =>
      (update(syncOutbox)..where((t) => t.id.equals(id))).write(
        SyncOutboxCompanion(
          status: const Value(SyncOutboxStatusValues.failedPermanent),
          lastError: Value(error),
          updatedAt: Value(now ?? DateTime.now()),
        ),
      );

  Future<int> resetStuckInFlight({DateTime? now}) =>
      (update(syncOutbox)
            ..where((t) => t.status.equals(SyncOutboxStatusValues.inFlight)))
          .write(
            SyncOutboxCompanion(
              status: const Value(SyncOutboxStatusValues.pending),
              updatedAt: Value(now ?? DateTime.now()),
            ),
          );

  /// Watches the count of active queued items (`pending` or `in_flight`).
  Stream<int> watchPendingCount() {
    final countExpr = syncOutbox.id.count();
    return (selectOnly(syncOutbox)
          ..where(
            syncOutbox.status.isIn([
              SyncOutboxStatusValues.pending,
              SyncOutboxStatusValues.inFlight,
            ]),
          )
          ..addColumns([countExpr]))
        .map((row) => row.read(countExpr) ?? 0)
        .watchSingle();
  }

  Stream<List<SyncOutboxRow>> watchFailedPermanent() =>
      (select(syncOutbox)
            ..where(
              (t) => t.status.equals(SyncOutboxStatusValues.failedPermanent),
            )
            ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)]))
          .watch();

  Future<List<SyncOutboxRow>> getAll() =>
      (select(syncOutbox)
            ..orderBy([
              (t) => OrderingTerm.asc(t.createdAt),
              (t) => OrderingTerm.asc(t.id),
            ]))
          .get();

  Future<void> clearAll() => delete(syncOutbox).go();
}
