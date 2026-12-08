import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/database/daos/expense_review_dao.dart';
import 'package:deduzai/core/database/tables/expense_reviews_table.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late ExpenseReviewDao dao;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    dao = db.expenseReviewDao;
  });

  tearDown(() async {
    await db.close();
  });

  group('ExpenseReviewDao', () {
    test('upsertReview inserts, updates, and clears nullable fields',
        () async {
      final t1 = DateTime(2026, 5, 1, 14);
      final tExp = DateTime(2026, 5, 1, 10);
      final t2 = DateTime(2026, 5, 2, 9);

      await dao.upsertReview(
        expenseId: 'exp-1',
        accountantId: 'acc-1',
        status: ExpenseReviewStatusValues.needsFix,
        note: 'Foto cortada',
        suggestedCategory: 'educacao',
        reviewedAt: t1,
        expenseUpdatedAtAtReview: tExp,
      );

      var row = await dao.getByExpenseId('exp-1');
      expect(row, isNotNull);
      expect(row!.accountantId, 'acc-1');
      expect(row.status, ExpenseReviewStatusValues.needsFix);
      expect(row.note, 'Foto cortada');
      expect(row.suggestedCategory, 'educacao');
      expect(row.reviewedAt, t1);
      expect(row.expenseUpdatedAtAtReview, tExp);
      expect(row.localResubmitted, isFalse);

      // Taxpayer edits locally -> flagged as resubmitted.
      await dao.markLocalResubmitted('exp-1');
      row = await dao.getByExpenseId('exp-1');
      expect(row!.localResubmitted, isTrue);

      // Accountant emits newer approval -> clears note/suggestion/resubmitted.
      await dao.upsertReview(
        expenseId: 'exp-1',
        accountantId: 'acc-1',
        status: ExpenseReviewStatusValues.approved,
        reviewedAt: t2,
      );

      row = await dao.getByExpenseId('exp-1');
      expect(row!.status, ExpenseReviewStatusValues.approved);
      expect(row.note, isNull);
      expect(row.suggestedCategory, isNull);
      expect(row.reviewedAt, t2);
      expect(row.expenseUpdatedAtAtReview, isNull);
      expect(row.localResubmitted, isFalse);
    });

    test('markLocalResubmitted ignores unknown expenseId safely', () async {
      await dao.markLocalResubmitted('missing-exp');
      expect(await dao.getByExpenseId('missing-exp'), isNull);
    });

    test('watchByExpenseId and watchAllMap emit reactive updates', () async {
      final t1 = DateTime(2026, 5, 3, 10);
      final singleEmissions = <ExpenseReviewRow?>[];
      final mapEmissions = <Map<String, ExpenseReviewRow>>[];

      final subSingle = dao.watchByExpenseId('exp-1').listen(
            singleEmissions.add,
          );
      final subMap = dao.watchAllMap().listen(mapEmissions.add);
      addTearDown(subSingle.cancel);
      addTearDown(subMap.cancel);

      await pumpEventQueue();
      expect(singleEmissions.last, isNull);
      expect(mapEmissions.last, isEmpty);

      await dao.upsertReview(
        expenseId: 'exp-1',
        accountantId: 'acc-1',
        status: ExpenseReviewStatusValues.pending,
        reviewedAt: t1,
      );
      await dao.upsertReview(
        expenseId: 'exp-2',
        accountantId: 'acc-1',
        status: ExpenseReviewStatusValues.approved,
        reviewedAt: t1,
      );
      await pumpEventQueue();

      expect(singleEmissions.last?.expenseId, 'exp-1');
      expect(mapEmissions.last.keys.toSet(), {'exp-1', 'exp-2'});

      await dao.markLocalResubmitted('exp-1');
      await pumpEventQueue();
      expect(singleEmissions.last?.localResubmitted, isTrue);
      expect(mapEmissions.last['exp-1']?.localResubmitted, isTrue);
    });

    test('deleteNotIn prunes stale reviews and empty set clears all', () async {
      final t1 = DateTime(2026, 5, 4, 11);
      await dao.upsertReview(
        expenseId: 'exp-1',
        accountantId: 'acc-1',
        status: ExpenseReviewStatusValues.approved,
        reviewedAt: t1,
      );
      await dao.upsertReview(
        expenseId: 'exp-2',
        accountantId: 'acc-1',
        status: ExpenseReviewStatusValues.needsFix,
        reviewedAt: t1,
      );
      await dao.upsertReview(
        expenseId: 'exp-3',
        accountantId: 'acc-1',
        status: ExpenseReviewStatusValues.pending,
        reviewedAt: t1,
      );

      await dao.deleteNotIn({'exp-1', 'exp-3'});
      expect(await dao.getByExpenseId('exp-1'), isNotNull);
      expect(await dao.getByExpenseId('exp-2'), isNull);
      expect(await dao.getByExpenseId('exp-3'), isNotNull);

      await dao.deleteNotIn({});
      expect(await dao.watchAllMap().first, isEmpty);

      await dao.upsertReview(
        expenseId: 'exp-4',
        accountantId: 'acc-1',
        status: ExpenseReviewStatusValues.approved,
        reviewedAt: t1,
      );
      await dao.clearAll();
      expect(await dao.getByExpenseId('exp-4'), isNull);
    });
  });
}
