import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/database/daos/dependents_dao.dart';
import 'package:deduzai/core/database/providers/database_providers.dart';
import 'package:deduzai/core/domain/models/relationship.dart';
import 'package:deduzai/features/accountant_sync/domain/sync_outbox_enqueuer.dart';
import 'package:drift/drift.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:uuid/uuid.dart';

part 'dependent_service.g.dart';

@riverpod
DependentService dependentService(Ref ref) => DependentService(
  ref.watch(dependentsDaoProvider),
  syncEnqueuer: ref.watch(syncOutboxEnqueuerProvider),
);

class DependentService {
  DependentService(this._dao, {SyncOutboxEnqueuer? syncEnqueuer})
    : _syncEnqueuer = syncEnqueuer;

  final DependentsDao _dao;
  final SyncOutboxEnqueuer? _syncEnqueuer;
  static const _uuid = Uuid();

  Future<String> create({
    required String name,
    required Relationship relationship,
    required DateTime birthDate,
  }) async {
    final id = _uuid.v4();
    final now = DateTime.now();
    await _dao.transaction(() async {
      await _dao.insertDependent(
        DependentsCompanion.insert(
          id: id,
          name: name,
          relationship: relationship.value,
          birthDate: birthDate,
          createdAt: now,
        ),
      );
      final enqueuer = _syncEnqueuer;
      if (enqueuer != null) {
        final created = await _findDependentById(id);
        if (created != null) {
          await enqueuer.enqueueDependent(created, now: now);
        }
      }
    });
    return id;
  }

  Future<void> update({
    required Dependent existing,
    String? name,
    Relationship? relationship,
    DateTime? birthDate,
  }) async {
    final now = DateTime.now();
    await _dao.transaction(() async {
      await _dao.updateDependent(
        DependentsCompanion(
          id: Value(existing.id),
          name: Value(name ?? existing.name),
          relationship:
              Value(relationship?.value ?? existing.relationship),
          birthDate: Value(birthDate ?? existing.birthDate),
          createdAt: Value(existing.createdAt),
          updatedAt: Value(now),
        ),
      );
      final enqueuer = _syncEnqueuer;
      if (enqueuer != null) {
        final updated = await _findDependentById(existing.id);
        if (updated != null) {
          await enqueuer.enqueueDependent(updated, now: now);
        }
      }
    });
  }

  Future<void> softDelete(String id) async {
    await _dao.transaction(() async {
      await _dao.softDelete(id);
      final enqueuer = _syncEnqueuer;
      if (enqueuer != null) {
        final deleted = await _findDependentById(id);
        if (deleted != null) {
          await enqueuer.enqueueDependent(deleted);
        }
      }
    });
  }

  Future<Dependent?> _findDependentById(String id) {
    final database = _dao.attachedDatabase;
    return (database.select(database.dependents)
          ..where((d) => d.id.equals(id)))
        .getSingleOrNull();
  }
}
