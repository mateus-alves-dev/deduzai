import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/database/tables/monthly_checkins_table.dart';
import 'package:drift/drift.dart';

part 'monthly_checkin_dao.g.dart';

@DriftAccessor(tables: [MonthlyCheckins])
class MonthlyCheckinDao extends DatabaseAccessor<AppDatabase>
    with _$MonthlyCheckinDaoMixin {
  MonthlyCheckinDao(super.attachedDatabase);

  Stream<List<MonthlyCheckin>> watchByYear(int year) =>
      (select(monthlyCheckins)
            ..where((c) => c.year.equals(year))
            ..orderBy([(c) => OrderingTerm.asc(c.month)]))
          .watch();

  Future<List<MonthlyCheckin>> getByYear(int year) =>
      (select(monthlyCheckins)
            ..where((c) => c.year.equals(year))
            ..orderBy([(c) => OrderingTerm.asc(c.month)]))
          .get();

  Future<MonthlyCheckin?> getByMonth(int year, int month) =>
      (select(monthlyCheckins)
            ..where((c) => c.year.equals(year) & c.month.equals(month)))
          .getSingleOrNull();

  Future<void> upsertCheckin({
    required int year,
    required int month,
    required String outcome,
    DateTime? now,
  }) async {
    final timestamp = now ?? DateTime.now();
    await transaction(() async {
      final existing = await getByMonth(year, month);
      await into(monthlyCheckins).insertOnConflictUpdate(
        MonthlyCheckinsCompanion.insert(
          year: year,
          month: month,
          outcome: outcome,
          completedAt: existing?.completedAt ?? timestamp,
          updatedAt: timestamp,
        ),
      );
    });
  }

  Future<int> deleteByMonth(int year, int month) =>
      (delete(monthlyCheckins)
            ..where((c) => c.year.equals(year) & c.month.equals(month)))
          .go();
}
