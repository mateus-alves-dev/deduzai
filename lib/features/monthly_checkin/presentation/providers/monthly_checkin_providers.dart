import 'dart:async';

import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/database/daos/monthly_checkin_dao.dart';
import 'package:deduzai/core/database/providers/database_providers.dart';
import 'package:deduzai/features/accountant_sync/domain/sync_outbox_enqueuer.dart';
import 'package:deduzai/features/monthly_checkin/domain/models/monthly_checkin_models.dart';
import 'package:deduzai/features/monthly_checkin/domain/monthly_checkin_service.dart';
import 'package:deduzai/features/notifications/domain/notification_scheduler.dart';
import 'package:deduzai/features/tax_readiness/domain/tax_readiness_audit_service.dart';
import 'package:deduzai/features/tax_readiness/presentation/providers/tax_readiness_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';

typedef MonthCheckinKey = ({int year, int month});

typedef HomeCheckinState = ({
  int fiscalYear,
  int upToDateCount,
  int eligibleMonthCount,
  MonthCheckinReport? actionableMonth,
});

/// Pure-Dart monthly check-in domain service instance.
final monthlyCheckinServiceProvider = Provider<MonthlyCheckinService>(
  (ref) => const MonthlyCheckinService(),
);

/// Injectable clock for evaluating monthly check-ins and Home card windows.
final monthlyCheckinClockProvider = Provider<DateTime Function()>(
  (ref) => DateTime.now,
);

/// Reactive 12-month [AnnualCheckinOverview] for a fiscal year.
final StreamProviderFamily<AnnualCheckinOverview, int>
    annualCheckinOverviewProvider =
    StreamProvider.family<AnnualCheckinOverview, int>((ref, year) {
      final service = ref.watch(monthlyCheckinServiceProvider);
      final fileExistsCheck = ref.watch(receiptFileExistsCheckerProvider);
      final clock = ref.watch(monthlyCheckinClockProvider);

      final expensesStream = ref.watch(expenseDaoProvider).watchByYear(year);
      final receiptsStream = ref
          .watch(receiptDaoProvider)
          .watchReceiptPathsByExpenseId();
      final recurringStream = ref.watch(recurringExpenseDaoProvider).watchAll();
      final checkinsStream = ref
          .watch(monthlyCheckinDaoProvider)
          .watchByYear(year);

      return _combineLatest4(
        expensesStream,
        receiptsStream,
        recurringStream,
        checkinsStream,
      ).asyncMap((tuple) async {
        final (expenses, receiptPaths, recurringTemplates, checkins) = tuple;

        final uniquePaths = <String>{};
        for (final expense in expenses) {
          uniquePaths.addAll(
            TaxReadinessAuditService.candidateReceiptPathsFor(
              expense,
              receiptPaths,
            ),
          );
        }

        final existingPaths = <String>{};
        if (uniquePaths.isNotEmpty) {
          final pathList = uniquePaths.toList(growable: false);
          final results = await Future.wait(pathList.map(fileExistsCheck));
          for (var i = 0; i < pathList.length; i++) {
            if (results[i]) {
              existingPaths.add(pathList[i]);
            }
          }
        }

        return service.evaluateYear(
          fiscalYear: year,
          expenses: expenses,
          receiptPathsByExpenseId: receiptPaths,
          recurringTemplates: recurringTemplates,
          checkins: checkins,
          fileExists: existingPaths.contains,
          asOf: clock(),
        );
      });
    });

/// Reactive [MonthCheckinReport] for a single `(year, month)` derived from
/// [annualCheckinOverviewProvider].
final ProviderFamily<AsyncValue<MonthCheckinReport>, MonthCheckinKey>
    monthCheckinReportProvider =
    Provider.family<AsyncValue<MonthCheckinReport>, MonthCheckinKey>((
      ref,
      key,
    ) {
      return ref
          .watch(annualCheckinOverviewProvider(key.year))
          .whenData((overview) => overview.months[key.month - 1]);
    });

/// Contextual Home check-in state highlighting at most one actionable month
/// (immediately prior month including Dec -> Jan rollover, or current month).
final homeCheckinStateProvider = Provider<AsyncValue<HomeCheckinState>>((ref) {
  final now = ref.watch(monthlyCheckinClockProvider)();
  final currentYearAsync = ref.watch(annualCheckinOverviewProvider(now.year));
  final prev = MonthlyCheckinService.previousMonthOf(now.year, now.month);
  final priorYearAsync = prev.year == now.year
      ? currentYearAsync
      : ref.watch(annualCheckinOverviewProvider(prev.year));

  return currentYearAsync.whenData((currentOverview) {
    final priorOverview = priorYearAsync.value;
    if (priorOverview == null) {
      return (
        fiscalYear: now.year,
        upToDateCount: currentOverview.upToDateCount,
        eligibleMonthCount: currentOverview.eligibleMonthCount,
        actionableMonth: null,
      );
    }

    final priorReport = priorOverview.months[prev.month - 1];
    final currentReport = currentOverview.months[now.month - 1];
    final actionable = MonthlyCheckinService.resolveHomeActionableMonth(
      priorMonth: priorReport,
      currentMonth: currentReport,
      asOf: now,
    );

    return (
      fiscalYear: now.year,
      upToDateCount: currentOverview.upToDateCount,
      eligibleMonthCount: currentOverview.eligibleMonthCount,
      actionableMonth: actionable,
    );
  });
});

/// Convenience provider exposing only the actionable Home check-in month.
final homeActionableMonthProvider =
    Provider<AsyncValue<MonthCheckinReport?>>(
      (ref) => ref
          .watch(homeCheckinStateProvider)
          .whenData((state) => state.actionableMonth),
    );

/// Coordinates saving and reopening monthly check-ins and refreshing local
/// reminder schedules afterwards.
final monthlyCheckinControllerProvider =
    NotifierProvider<MonthlyCheckinController, AsyncValue<void>>(
      MonthlyCheckinController.new,
    );

class MonthlyCheckinController extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  Future<void> completeMonth({required int year, required int month}) =>
      _saveOutcome(
        year: year,
        month: month,
        outcome: MonthlyCheckinOutcome.completed,
      );

  Future<void> confirmNoExpenses({required int year, required int month}) =>
      _saveOutcome(
        year: year,
        month: month,
        outcome: MonthlyCheckinOutcome.noExpenses,
      );

  Future<void> reopenMonth({required int year, required int month}) async {
    state = const AsyncLoading();
    try {
      final dao = ref.read(monthlyCheckinDaoProvider);
      final attachedDb = _attachedDatabaseOrNull(dao);
      if (attachedDb == null) {
        await dao.deleteByMonth(year, month);
      } else {
        await attachedDb.transaction(() async {
          await dao.deleteByMonth(year, month);
          await ref
              .read(syncOutboxEnqueuerProvider)
              .enqueueMonthlyCheckinDelete(year: year, month: month);
        });
      }
      await _rescheduleNotificationsSafely();
      if (ref.mounted) {
        state = const AsyncData(null);
      }
    } on Object catch (error, stackTrace) {
      if (ref.mounted) {
        state = AsyncError(error, stackTrace);
      }
      rethrow;
    }
  }

  Future<void> _saveOutcome({
    required int year,
    required int month,
    required MonthlyCheckinOutcome outcome,
  }) async {
    state = const AsyncLoading();
    try {
      final now = ref.read(monthlyCheckinClockProvider)();
      final dao = ref.read(monthlyCheckinDaoProvider);
      final attachedDb = _attachedDatabaseOrNull(dao);
      if (attachedDb == null) {
        await dao.upsertCheckin(
          year: year,
          month: month,
          outcome: outcome.value,
          now: now,
        );
      } else {
        await attachedDb.transaction(() async {
          await dao.upsertCheckin(
            year: year,
            month: month,
            outcome: outcome.value,
            now: now,
          );
          final saved = await dao.getByMonth(year, month);
          if (saved != null) {
            await ref
                .read(syncOutboxEnqueuerProvider)
                .enqueueMonthlyCheckin(saved, now: now);
          }
        });
      }
      await _rescheduleNotificationsSafely();
      if (ref.mounted) {
        state = const AsyncData(null);
      }
    } on Object catch (error, stackTrace) {
      if (ref.mounted) {
        state = AsyncError(error, stackTrace);
      }
      rethrow;
    }
  }

  AppDatabase? _attachedDatabaseOrNull(MonthlyCheckinDao dao) {
    try {
      return dao.attachedDatabase;
    } on Object {
      return null;
    }
  }

  Future<void> _rescheduleNotificationsSafely() async {
    try {
      await ref.read(notificationSchedulerProvider).scheduleAll();
    } on Object {
      // Never fail local check-in persistence if platform notification plugin
      // is unavailable or rejects scheduling.
    }
  }
}

Stream<(A, B, C, D)> _combineLatest4<A, B, C, D>(
  Stream<A> streamA,
  Stream<B> streamB,
  Stream<C> streamC,
  Stream<D> streamD,
) {
  late StreamController<(A, B, C, D)> controller;
  StreamSubscription<A>? subA;
  StreamSubscription<B>? subB;
  StreamSubscription<C>? subC;
  StreamSubscription<D>? subD;

  var hasA = false;
  var hasB = false;
  var hasC = false;
  var hasD = false;
  late A latestA;
  late B latestB;
  late C latestC;
  late D latestD;
  var doneCount = 0;

  void emitIfReady() {
    if (hasA && hasB && hasC && hasD && !controller.isClosed) {
      controller.add((latestA, latestB, latestC, latestD));
    }
  }

  void onDone() {
    doneCount++;
    if (doneCount == 4 && !controller.isClosed) {
      unawaited(controller.close());
    }
  }

  controller = StreamController<(A, B, C, D)>(
    onListen: () {
      subA = streamA.listen(
        (v) {
          latestA = v;
          hasA = true;
          emitIfReady();
        },
        onError: controller.addError,
        onDone: onDone,
      );
      subB = streamB.listen(
        (v) {
          latestB = v;
          hasB = true;
          emitIfReady();
        },
        onError: controller.addError,
        onDone: onDone,
      );
      subC = streamC.listen(
        (v) {
          latestC = v;
          hasC = true;
          emitIfReady();
        },
        onError: controller.addError,
        onDone: onDone,
      );
      subD = streamD.listen(
        (v) {
          latestD = v;
          hasD = true;
          emitIfReady();
        },
        onError: controller.addError,
        onDone: onDone,
      );
    },
    onCancel: () async {
      await Future.wait([
        if (subA != null) subA!.cancel(),
        if (subB != null) subB!.cancel(),
        if (subC != null) subC!.cancel(),
        if (subD != null) subD!.cancel(),
      ]);
    },
  );

  return controller.stream;
}
