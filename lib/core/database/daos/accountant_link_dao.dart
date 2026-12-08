import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/database/tables/accountant_link_state_table.dart';
import 'package:drift/drift.dart';

part 'accountant_link_dao.g.dart';

@DriftAccessor(tables: [AccountantLinkState])
class AccountantLinkDao extends DatabaseAccessor<AppDatabase>
    with _$AccountantLinkDaoMixin {
  AccountantLinkDao(super.attachedDatabase);

  Future<AccountantLinkStateRow?> getState() =>
      (select(accountantLinkState)..where((t) => t.id.equals(1)))
          .getSingleOrNull();

  Stream<AccountantLinkStateRow?> watchState() =>
      (select(accountantLinkState)..where((t) => t.id.equals(1)))
          .watchSingleOrNull();

  Future<bool> isLinked() async {
    final row = await getState();
    return row != null &&
        row.status == AccountantLinkStatusValues.linked &&
        row.activeAccountantId != null;
  }

  Future<void> upsertState(AccountantLinkStateCompanion entry) =>
      into(accountantLinkState).insertOnConflictUpdate(
        entry.copyWith(id: const Value(1)),
      );

  Future<void> updateStatus(String status) =>
      (update(accountantLinkState)..where((t) => t.id.equals(1))).write(
        AccountantLinkStateCompanion(status: Value(status)),
      );

  Future<void> updateLastSyncedAt(DateTime syncedAt) =>
      (update(accountantLinkState)..where((t) => t.id.equals(1))).write(
        AccountantLinkStateCompanion(lastSyncedAt: Value(syncedAt)),
      );

  Future<void> clear() => delete(accountantLinkState).go();
}
