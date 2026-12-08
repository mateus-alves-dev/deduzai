import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/database/daos/monthly_checkin_dao.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late MonthlyCheckinDao dao;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    dao = db.monthlyCheckinDao;
  });

  tearDown(() async {
    await db.close();
  });

  group('MonthlyCheckinDao', () {
    test('upsertCheckin inserts and updates idempotently per (year, month)',
        () async {
      final firstTime = DateTime(2026, 11, 30, 10);
      final secondTime = DateTime(2026, 12, 1, 14);

      await dao.upsertCheckin(
        year: 2026,
        month: 11,
        outcome: 'completed',
        now: firstTime,
      );

      var rows = await dao.getByYear(2026);
      expect(rows, hasLength(1));
      expect(rows.single.outcome, 'completed');
      expect(rows.single.completedAt, firstTime);
      expect(rows.single.updatedAt, firstTime);

      await dao.upsertCheckin(
        year: 2026,
        month: 11,
        outcome: 'no_expenses',
        now: secondTime,
      );

      rows = await dao.getByYear(2026);
      expect(rows, hasLength(1));
      expect(rows.single.outcome, 'no_expenses');
      expect(rows.single.completedAt, firstTime);
      expect(rows.single.updatedAt, secondTime);
    });

    test('watchByYear emits ordered months strictly for requested year',
        () async {
      final emissions = <List<MonthlyCheckin>>[];
      final sub = dao.watchByYear(2026).listen(emissions.add);
      addTearDown(sub.cancel);

      await pumpEventQueue();
      expect(emissions.last, isEmpty);

      await dao.upsertCheckin(
        year: 2026,
        month: 11,
        outcome: 'completed',
        now: DateTime(2026, 11, 29),
      );
      await dao.upsertCheckin(
        year: 2025,
        month: 12,
        outcome: 'completed',
        now: DateTime(2026, 1, 2),
      );
      await dao.upsertCheckin(
        year: 2026,
        month: 3,
        outcome: 'no_expenses',
        now: DateTime(2026, 3, 30),
      );
      await pumpEventQueue();

      final latest2026 = emissions.last;
      expect(latest2026.map((r) => r.month).toList(), [3, 11]);
      expect(latest2026.every((r) => r.year == 2026), isTrue);
    });

    test('deleteByMonth removes only the targeted month record', () async {
      final t = DateTime(2026, 11, 28);
      await dao.upsertCheckin(
        year: 2026,
        month: 10,
        outcome: 'completed',
        now: t,
      );
      await dao.upsertCheckin(
        year: 2026,
        month: 11,
        outcome: 'completed',
        now: t,
      );

      final deleted = await dao.deleteByMonth(2026, 10);
      expect(deleted, 1);
      expect(await dao.getByMonth(2026, 10), isNull);
      expect(await dao.getByMonth(2026, 11), isNotNull);
    });
  });
}
