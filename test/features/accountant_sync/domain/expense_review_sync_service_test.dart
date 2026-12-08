import 'dart:async';

import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/database/tables/accountant_link_state_table.dart';
import 'package:deduzai/core/database/tables/expense_reviews_table.dart';
import 'package:deduzai/core/domain/models/category.dart';
import 'package:deduzai/features/accountant_sync/data/accountant_cloud_gateways.dart';
import 'package:deduzai/features/accountant_sync/domain/expense_review_sync_service.dart';
import 'package:deduzai/features/accountant_sync/domain/models/expense_review.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockReviewCloudGateway extends Mock implements ReviewCloudGateway {}

ExpenseReview _toDomainModel(ExpenseReviewRow row) {
  DeductionCategory? suggestedCategory;
  if (row.suggestedCategory != null) {
    for (final category in DeductionCategory.values) {
      if (category.name == row.suggestedCategory) {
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

void main() {
  late AppDatabase db;
  late _MockReviewCloudGateway gateway;
  late ExpenseReviewSyncService service;

  Future<void> setLinkState({
    String status = AccountantLinkStatusValues.linked,
    String? clientUid = 'client-1',
    String? accountantId = 'acc-1',
  }) {
    return db.accountantLinkDao.upsertState(
      AccountantLinkStateCompanion.insert(
        clientUid: Value(clientUid),
        activeAccountantId: Value(accountantId),
        status: Value(status),
      ),
    );
  }

  Future<void> insertExpense({
    required String id,
    DateTime? updatedAt,
  }) {
    return db.expenseDao.insertExpense(
      ExpensesCompanion.insert(
        id: id,
        date: DateTime(2026, 5),
        category: DeductionCategory.saude.name,
        amountInCents: 15000,
        description: 'Consulta médica',
        createdAt: DateTime(2026, 5, 1, 9),
        updatedAt: Value(updatedAt),
      ),
    );
  }

  Future<void> insertReceipt({
    required String id,
    required String expenseId,
  }) {
    return db.receiptDao.insertReceipt(
      ReceiptsCompanion.insert(
        id: id,
        expenseId: expenseId,
        localPath: 'receipt_$id.jpg',
        createdAt: DateTime(2026, 5, 1, 9),
      ),
    );
  }

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    gateway = _MockReviewCloudGateway();
    service = ExpenseReviewSyncService(db: db, reviewGateway: gateway);
  });

  tearDown(() async {
    await service.dispose();
    await db.close();
  });

  group('ExpenseReviewSyncService', () {
    test(
      'startListening and refreshOnce invoke zero gateway methods when '
      'unlinked or incomplete',
      () async {
        // Null state (organic offline user).
        await service.startListening();
        await service.refreshOnce();
        verifyZeroInteractions(gateway);

        // Explicit unlinked / linking / auth_expired / missing IDs.
        for (final entry in [
          (AccountantLinkStatusValues.unlinked, 'client-1', 'acc-1'),
          (AccountantLinkStatusValues.linking, 'client-1', 'acc-1'),
          (AccountantLinkStatusValues.authExpired, 'client-1', 'acc-1'),
          (AccountantLinkStatusValues.linked, null, 'acc-1'),
          (AccountantLinkStatusValues.linked, 'client-1', null),
        ]) {
          await setLinkState(
            status: entry.$1,
            clientUid: entry.$2,
            accountantId: entry.$3,
          );
          await service.startListening();
          await service.refreshOnce();
        }

        verifyZeroInteractions(gateway);
      },
    );

    test(
      'watchReviews persists incoming pending, approved, and needs_fix '
      'reviews into ExpenseReviews',
      () async {
        final exp1UpdatedAt = DateTime(2026, 5, 1, 10);
        final exp2UpdatedAt = DateTime(2026, 5, 2, 11);
        await insertExpense(id: 'exp-1', updatedAt: exp1UpdatedAt);
        await insertExpense(id: 'exp-2', updatedAt: exp2UpdatedAt);
        await insertExpense(id: 'exp-3');
        await setLinkState();

        final controller = StreamController<List<ExpenseReview>>();
        addTearDown(controller.close);
        when(
          () => gateway.watchReviews('client-1'),
        ).thenAnswer((_) => controller.stream);

        await service.startListening();
        // Repeated startListening for same clientUid is a no-op.
        await service.startListening();
        verify(() => gateway.watchReviews('client-1')).called(1);

        final r1Time = DateTime(2026, 5, 3, 14);
        final r2Time = DateTime(2026, 5, 3, 15);
        final r3Time = DateTime(2026, 5, 3, 16);

        controller.add([
          ExpenseReview(
            expenseId: 'exp-1',
            accountantId: 'acc-1',
            status: ExpenseReviewStatus.pending,
            reviewedAt: r1Time,
          ),
          ExpenseReview(
            expenseId: 'exp-2',
            accountantId: 'acc-1',
            status: ExpenseReviewStatus.approved,
            reviewedAt: r2Time,
          ),
          ExpenseReview(
            expenseId: 'exp-3',
            accountantId: 'acc-1',
            status: ExpenseReviewStatus.needsFix,
            reviewedAt: r3Time,
            note: 'Foto do recibo cortada',
            suggestedCategory: DeductionCategory.educacao,
          ),
        ]);
        await pumpEventQueue();

        final row1 = await db.expenseReviewDao.getByExpenseId('exp-1');
        final row2 = await db.expenseReviewDao.getByExpenseId('exp-2');
        final row3 = await db.expenseReviewDao.getByExpenseId('exp-3');

        expect(row1, isNotNull);
        expect(row1!.status, ExpenseReviewStatusValues.pending);
        expect(row1.accountantId, 'acc-1');
        expect(row1.reviewedAt, r1Time);
        expect(row1.expenseUpdatedAtAtReview, exp1UpdatedAt);
        expect(row1.localResubmitted, isFalse);
        expect(_toDomainModel(row1).displayLabel, 'Aguardando revisão');

        expect(row2, isNotNull);
        expect(row2!.status, ExpenseReviewStatusValues.approved);
        expect(row2.expenseUpdatedAtAtReview, exp2UpdatedAt);
        expect(row2.localResubmitted, isFalse);
        expect(_toDomainModel(row2).displayLabel, 'Aprovado');

        expect(row3, isNotNull);
        expect(row3!.status, ExpenseReviewStatusValues.needsFix);
        expect(row3.note, 'Foto do recibo cortada');
        expect(row3.suggestedCategory, DeductionCategory.educacao.name);
        expect(row3.expenseUpdatedAtAtReview, isNull);
        expect(row3.localResubmitted, isFalse);
        expect(_toDomainModel(row3).displayLabel, 'Precisa de ajuste');
      },
    );

    test(
      'refreshOnce persists fetched reviews and handles errors safely',
      () async {
        final updatedAt = DateTime(2026, 5, 4, 8);
        await insertExpense(id: 'exp-1', updatedAt: updatedAt);
        await setLinkState();

        final reviewTime = DateTime(2026, 5, 4, 9);
        when(() => gateway.fetchReviews('client-1')).thenAnswer(
          (_) async => [
            ExpenseReview(
              expenseId: 'exp-1',
              accountantId: 'acc-1',
              status: ExpenseReviewStatus.approved,
              reviewedAt: reviewTime,
            ),
          ],
        );

        await service.refreshOnce();
        final row = await db.expenseReviewDao.getByExpenseId('exp-1');
        expect(row, isNotNull);
        expect(row!.status, ExpenseReviewStatusValues.approved);
        expect(row.expenseUpdatedAtAtReview, updatedAt);

        when(
          () => gateway.fetchReviews('client-1'),
        ).thenThrow(Exception('network unavailable'));
        await expectLater(service.refreshOnce(), completes);
      },
    );

    test(
      'stream errors do not crash and subsequent snapshots continue syncing',
      () async {
        await insertExpense(id: 'exp-1');
        await setLinkState();

        final controller = StreamController<List<ExpenseReview>>();
        addTearDown(controller.close);
        when(
          () => gateway.watchReviews('client-1'),
        ).thenAnswer((_) => controller.stream);

        await service.startListening();

        controller.addError(Exception('transient firestore error'));
        await pumpEventQueue();

        controller.add([
          ExpenseReview(
            expenseId: 'exp-1',
            accountantId: 'acc-1',
            status: ExpenseReviewStatus.approved,
            reviewedAt: DateTime(2026, 5, 5, 10),
          ),
        ]);
        await pumpEventQueue();

        final row = await db.expenseReviewDao.getByExpenseId('exp-1');
        expect(row, isNotNull);
        expect(row!.status, ExpenseReviewStatusValues.approved);
      },
    );

    test(
      'concurrent edit and review keeps Reenviado para revisão until newer '
      'review or status change arrives',
      () async {
        final tExpense0 = DateTime(2026, 5, 1, 9);
        final tExpense1 = DateTime(2026, 5, 2, 12);
        final tReview1 = DateTime(2026, 5, 1, 14, 0, 0, 450);
        final tReviewOlder = DateTime(2026, 5, 1, 13);
        final tReview2 = DateTime(2026, 5, 3, 10);
        final tReview3 = DateTime(2026, 5, 4, 16);

        await insertExpense(id: 'exp-fix', updatedAt: tExpense0);
        await insertExpense(id: 'exp-ok', updatedAt: tExpense0);
        await insertExpense(id: 'exp-none', updatedAt: tExpense0);
        await setLinkState();

        final controller = StreamController<List<ExpenseReview>>();
        addTearDown(controller.close);
        when(
          () => gateway.watchReviews('client-1'),
        ).thenAnswer((_) => controller.stream);

        await service.startListening();

        final initialNeedsFix = ExpenseReview(
          expenseId: 'exp-fix',
          accountantId: 'acc-1',
          status: ExpenseReviewStatus.needsFix,
          reviewedAt: tReview1,
          note: 'Falta CNPJ',
          suggestedCategory: DeductionCategory.saude,
        );
        final initialApproved = ExpenseReview(
          expenseId: 'exp-ok',
          accountantId: 'acc-1',
          status: ExpenseReviewStatus.approved,
          reviewedAt: tReview1,
        );

        controller.add([initialNeedsFix, initialApproved]);
        await pumpEventQueue();

        // Taxpayer edits flagged expense -> marked locally resubmitted.
        await db.expenseDao.updateExpense(
          ExpensesCompanion(
            id: const Value('exp-fix'),
            date: Value(DateTime(2026, 5)),
            category: Value(DeductionCategory.saude.name),
            amountInCents: const Value(15000),
            description: const Value('Consulta médica'),
            cnpj: const Value('12345678000199'),
            createdAt: Value(DateTime(2026, 5, 1, 9)),
            updatedAt: Value(tExpense1),
          ),
        );
        await service.markExpenseEdited('exp-fix');
        // Approved and unreviewed expenses are unaffected by markExpenseEdited.
        await service.markExpenseEdited('exp-ok');
        await service.markExpenseEdited('exp-none');

        var fixRow = await db.expenseReviewDao.getByExpenseId('exp-fix');
        expect(fixRow!.localResubmitted, isTrue);
        expect(
          _toDomainModel(fixRow).displayLabel,
          'Reenviado para revisão',
        );
        final okRow = await db.expenseReviewDao.getByExpenseId('exp-ok');
        expect(okRow!.localResubmitted, isFalse);
        expect(await db.expenseReviewDao.getByExpenseId('exp-none'), isNull);

        // Re-emitting the exact same needs_fix review preserves
        // localResubmitted == true even when timestamp had milliseconds.
        controller.add([initialNeedsFix, initialApproved]);
        await pumpEventQueue();

        fixRow = await db.expenseReviewDao.getByExpenseId('exp-fix');
        expect(fixRow!.localResubmitted, isTrue);
        expect(
          _toDomainModel(fixRow).displayLabel,
          'Reenviado para revisão',
        );

        // Re-emitting an even older needs_fix review preserves resubmitted.
        controller.add([
          initialNeedsFix.copyWith(reviewedAt: tReviewOlder),
          initialApproved,
        ]);
        await pumpEventQueue();

        fixRow = await db.expenseReviewDao.getByExpenseId('exp-fix');
        expect(fixRow!.localResubmitted, isTrue);

        // Emitting a strictly newer needs_fix review clears localResubmitted.
        controller.add([
          ExpenseReview(
            expenseId: 'exp-fix',
            accountantId: 'acc-1',
            status: ExpenseReviewStatus.needsFix,
            reviewedAt: tReview2,
            note: 'CNPJ ilegível no anexo',
          ),
          initialApproved,
        ]);
        await pumpEventQueue();

        fixRow = await db.expenseReviewDao.getByExpenseId('exp-fix');
        expect(fixRow!.localResubmitted, isFalse);
        expect(fixRow.note, 'CNPJ ilegível no anexo');
        expect(fixRow.suggestedCategory, isNull);
        expect(fixRow.expenseUpdatedAtAtReview, tExpense1);
        expect(_toDomainModel(fixRow).displayLabel, 'Precisa de ajuste');

        // Edit again, then accountant approves -> clears localResubmitted.
        await service.markExpenseEdited('exp-fix');
        fixRow = await db.expenseReviewDao.getByExpenseId('exp-fix');
        expect(fixRow!.localResubmitted, isTrue);

        controller.add([
          ExpenseReview(
            expenseId: 'exp-fix',
            accountantId: 'acc-1',
            status: ExpenseReviewStatus.approved,
            reviewedAt: tReview3,
          ),
          initialApproved,
        ]);
        await pumpEventQueue();

        fixRow = await db.expenseReviewDao.getByExpenseId('exp-fix');
        expect(fixRow!.localResubmitted, isFalse);
        expect(fixRow.status, ExpenseReviewStatusValues.approved);
        expect(fixRow.note, isNull);
        expect(_toDomainModel(fixRow).displayLabel, 'Aprovado');
      },
    );

    test('remote review removal prunes stale rows via deleteNotIn', () async {
      await setLinkState();

      final controller = StreamController<List<ExpenseReview>>();
      addTearDown(controller.close);
      when(
        () => gateway.watchReviews('client-1'),
      ).thenAnswer((_) => controller.stream);

      await service.startListening();

      final t1 = DateTime(2026, 5, 6, 10);
      controller.add([
        ExpenseReview(
          expenseId: 'exp-1',
          accountantId: 'acc-1',
          status: ExpenseReviewStatus.pending,
          reviewedAt: t1,
        ),
        ExpenseReview(
          expenseId: 'exp-2',
          accountantId: 'acc-1',
          status: ExpenseReviewStatus.approved,
          reviewedAt: t1,
        ),
        ExpenseReview(
          expenseId: 'exp-3',
          accountantId: 'acc-1',
          status: ExpenseReviewStatus.needsFix,
          reviewedAt: t1,
        ),
      ]);
      await pumpEventQueue();

      expect((await db.expenseReviewDao.watchAllMap().first).length, 3);

      // Remove exp-2 remotely.
      controller.add([
        ExpenseReview(
          expenseId: 'exp-1',
          accountantId: 'acc-1',
          status: ExpenseReviewStatus.pending,
          reviewedAt: t1,
        ),
        ExpenseReview(
          expenseId: 'exp-3',
          accountantId: 'acc-1',
          status: ExpenseReviewStatus.needsFix,
          reviewedAt: t1,
        ),
      ]);
      await pumpEventQueue();

      final remaining = await db.expenseReviewDao.watchAllMap().first;
      expect(remaining.keys.toSet(), {'exp-1', 'exp-3'});

      // Remove all reviews remotely.
      controller.add(const []);
      await pumpEventQueue();

      expect(await db.expenseReviewDao.watchAllMap().first, isEmpty);
    });

    test(
      'stopAndClearOnUnlink cancels stream, clears ExpenseReviews, and leaves '
      'local Expenses and Receipts intact',
      () async {
        await insertExpense(id: 'exp-1', updatedAt: DateTime(2026, 5, 1, 10));
        await insertExpense(id: 'exp-2');
        await insertReceipt(id: 'rec-1', expenseId: 'exp-1');
        await setLinkState();

        var cancelled = false;
        final controller = StreamController<List<ExpenseReview>>(
          onCancel: () {
            cancelled = true;
          },
        );
        addTearDown(() async {
          if (!controller.isClosed) {
            await controller.close();
          }
        });
        when(
          () => gateway.watchReviews('client-1'),
        ).thenAnswer((_) => controller.stream);

        await service.startListening();

        controller.add([
          ExpenseReview(
            expenseId: 'exp-1',
            accountantId: 'acc-1',
            status: ExpenseReviewStatus.needsFix,
            reviewedAt: DateTime(2026, 5, 2, 11),
            note: 'Anexar recibo',
          ),
        ]);
        await pumpEventQueue();
        expect(await db.expenseReviewDao.getByExpenseId('exp-1'), isNotNull);

        await service.stopAndClearOnUnlink();

        expect(cancelled, isTrue);
        expect(controller.hasListener, isFalse);
        expect(await db.expenseReviewDao.watchAllMap().first, isEmpty);

        // Taxpayer expenses and receipts remain untouched.
        final expenses = await db.expenseDao.getAll();
        expect(expenses.map((e) => e.id).toSet(), {'exp-1', 'exp-2'});
        final receipts = await db.receiptDao.getReceiptsByExpenseIds(['exp-1']);
        expect(receipts['exp-1']?.map((r) => r.id).toList(), ['rec-1']);
      },
    );

    test(
      'startListening stops prior listener without clearing reviews when '
      'link becomes authExpired and switches cleanly when clientUid changes',
      () async {
        await setLinkState();

        var cancelledFirst = false;
        final firstController = StreamController<List<ExpenseReview>>(
          onCancel: () {
            cancelledFirst = true;
          },
        );
        final secondController = StreamController<List<ExpenseReview>>();
        addTearDown(firstController.close);
        addTearDown(secondController.close);

        when(
          () => gateway.watchReviews('client-1'),
        ).thenAnswer((_) => firstController.stream);
        when(
          () => gateway.watchReviews('client-2'),
        ).thenAnswer((_) => secondController.stream);

        await service.startListening();
        firstController.add([
          ExpenseReview(
            expenseId: 'exp-1',
            accountantId: 'acc-1',
            status: ExpenseReviewStatus.approved,
            reviewedAt: DateTime(2026, 5, 7, 9),
          ),
        ]);
        await pumpEventQueue();

        // Transition to auth_expired -> cancels stream, retains cached review.
        await setLinkState(
          status: AccountantLinkStatusValues.authExpired,
        );
        await service.startListening();

        expect(cancelledFirst, isTrue);
        expect(await db.expenseReviewDao.getByExpenseId('exp-1'), isNotNull);

        // Relink with different clientUid -> subscribes to new client stream.
        await setLinkState(
          clientUid: 'client-2',
        );
        await service.startListening();
        verify(() => gateway.watchReviews('client-2')).called(1);

        secondController.add([
          ExpenseReview(
            expenseId: 'exp-2',
            accountantId: 'acc-1',
            status: ExpenseReviewStatus.pending,
            reviewedAt: DateTime(2026, 5, 7, 10),
          ),
        ]);
        await pumpEventQueue();

        expect(await db.expenseReviewDao.getByExpenseId('exp-1'), isNull);
        expect(await db.expenseReviewDao.getByExpenseId('exp-2'), isNotNull);
      },
    );

    test(
      'concurrent startListening calls subscribe once and '
      'stopAndClearOnUnlink discards in-flight refreshOnce results',
      () async {
        await setLinkState();

        final controller = StreamController<List<ExpenseReview>>();
        addTearDown(controller.close);
        when(
          () => gateway.watchReviews('client-1'),
        ).thenAnswer((_) => controller.stream);

        await Future.wait([
          service.startListening(),
          service.startListening(),
        ]);
        verify(() => gateway.watchReviews('client-1')).called(1);

        final fetchCompleter = Completer<List<ExpenseReview>>();
        when(
          () => gateway.fetchReviews('client-1'),
        ).thenAnswer((_) => fetchCompleter.future);

        final refreshFuture = service.refreshOnce();
        await pumpEventQueue();

        // Unlink while refreshOnce is awaiting cloud response.
        await service.stopAndClearOnUnlink();

        fetchCompleter.complete([
          ExpenseReview(
            expenseId: 'exp-stale',
            accountantId: 'acc-1',
            status: ExpenseReviewStatus.approved,
            reviewedAt: DateTime(2026, 5, 8, 9),
          ),
        ]);
        await refreshFuture;

        expect(await db.expenseReviewDao.getByExpenseId('exp-stale'), isNull);
      },
    );
  });
}
