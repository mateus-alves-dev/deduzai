import 'dart:async';

import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/database/providers/database_providers.dart';
import 'package:deduzai/core/domain/models/category.dart';
import 'package:deduzai/features/monthly_checkin/domain/models/monthly_checkin_models.dart';
import 'package:deduzai/features/monthly_checkin/presentation/providers/monthly_checkin_providers.dart';
import 'package:deduzai/features/notifications/domain/notification_scheduler.dart';
import 'package:deduzai/features/tax_readiness/presentation/providers/tax_readiness_providers.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockNotificationScheduler extends Mock
    implements NotificationScheduler {}

void main() {
  late AppDatabase db;
  late _MockNotificationScheduler mockScheduler;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    mockScheduler = _MockNotificationScheduler();
    when(() => mockScheduler.scheduleAll()).thenAnswer((_) async {});
  });

  tearDown(() async {
    await db.close();
  });

  ProviderContainer createContainer({required DateTime now}) {
    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        monthlyCheckinClockProvider.overrideWithValue(() => now),
        receiptFileExistsCheckerProvider.overrideWithValue((_) async => true),
        notificationSchedulerProvider.overrideWithValue(mockScheduler),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  Future<AnnualCheckinOverview> waitForOverview(
    ProviderContainer container,
    int year,
    bool Function(AnnualCheckinOverview overview) predicate,
  ) async {
    final completer = Completer<AnnualCheckinOverview>();
    final sub = container.listen<AsyncValue<AnnualCheckinOverview>>(
      annualCheckinOverviewProvider(year),
      (prev, next) {
        final value = next.value;
        if (!next.isLoading &&
            value != null &&
            predicate(value) &&
            !completer.isCompleted) {
          completer.complete(value);
        }
      },
      fireImmediately: true,
    );
    addTearDown(sub.close);
    return completer.future.timeout(const Duration(seconds: 5));
  }

  Future<HomeCheckinState> waitForHomeState(
    ProviderContainer container,
    bool Function(HomeCheckinState state) predicate,
  ) async {
    final completer = Completer<HomeCheckinState>();
    final sub = container.listen<AsyncValue<HomeCheckinState>>(
      homeCheckinStateProvider,
      (prev, next) {
        final value = next.value;
        if (!next.isLoading &&
            value != null &&
            predicate(value) &&
            !completer.isCompleted) {
          completer.complete(value);
        }
      },
      fireImmediately: true,
    );
    addTearDown(sub.close);
    return completer.future.timeout(const Duration(seconds: 5));
  }

  group('monthlyCheckinProviders', () {
    test(
      'reacts to expense insertion, receipt attachment, and check-in '
      'save/reopen',
      () async {
        final now = DateTime(2026, 12, 6);
        final container = createContainer(now: now);

        final keepAlive = container.listen(
          annualCheckinOverviewProvider(2026),
          (_, _) {},
        );
        addTearDown(keepAlive.close);

        final initial = await waitForOverview(
          container,
          2026,
          (o) => o.upToDateCount == 0,
        );
        expect(initial.months[10].status, MonthCheckinStatus.open);

        await db.expenseDao.insertExpense(
          ExpensesCompanion.insert(
            id: 'exp-nov',
            date: DateTime(2026, 11, 10),
            category: DeductionCategory.saude.name,
            amountInCents: 30000,
            description: 'Exame',
            createdAt: now,
          ),
        );

        await waitForOverview(
          container,
          2026,
          (o) => o.months[10].expenseCount == 1,
        );

        final novBefore = container
            .read(monthCheckinReportProvider((year: 2026, month: 11)))
            .value;
        expect(novBefore?.status, MonthCheckinStatus.needsReview);
        expect(novBefore?.missingReceipts, hasLength(1));

        await db.receiptDao.insertReceipt(
          ReceiptsCompanion.insert(
            id: 'rec-nov',
            expenseId: 'exp-nov',
            localPath: '/docs/rec.jpg',
            createdAt: now,
          ),
        );
        await db.monthlyCheckinDao.upsertCheckin(
          year: 2026,
          month: 11,
          outcome: 'completed',
          now: now,
        );

        final closedWithIssues = await waitForOverview(
          container,
          2026,
          (o) => o.months[10].status == MonthCheckinStatus.closedWithIssues,
        );
        expect(closedWithIssues.upToDateCount, 0);

        // Update CNPJ and beneficiario -> auto-upgrades to upToDate!
        await db.expenseDao.updateExpense(
          ExpensesCompanion(
            id: const Value('exp-nov'),
            date: Value(DateTime(2026, 11, 10)),
            category: Value(DeductionCategory.saude.name),
            amountInCents: const Value(30000),
            description: const Value('Exame'),
            cnpj: const Value('11222333000181'),
            beneficiario: const Value('Lab Central'),
            createdAt: Value(now),
          ),
        );

        final resolved = await waitForOverview(
          container,
          2026,
          (o) => o.months[10].status == MonthCheckinStatus.upToDate,
        );
        expect(resolved.upToDateCount, 1);
      },
    );

    test(
      'homeCheckinStateProvider handles Dec -> Jan rollover cleanly',
      () async {
        final janNow = DateTime(2027, 1, 2, 10);
        final container = createContainer(now: janNow);

        final keepHome = container.listen(
          homeCheckinStateProvider,
          (_, _) {},
        );
        addTearDown(keepHome.close);

        final initialHome = await waitForHomeState(
          container,
          (s) => s.actionableMonth != null,
        );
        expect(initialHome.fiscalYear, 2027);
        expect(initialHome.actionableMonth?.year, 2026);
        expect(initialHome.actionableMonth?.month, 12);
        expect(
          container.read(homeActionableMonthProvider).value?.month,
          12,
        );

        await container
            .read(monthlyCheckinControllerProvider.notifier)
            .confirmNoExpenses(year: 2026, month: 12);

        final updatedHome = await waitForHomeState(
          container,
          (s) => s.actionableMonth == null,
        );
        expect(updatedHome.actionableMonth, isNull);
        expect(container.read(homeActionableMonthProvider).value, isNull);
      },
    );

    test(
      'MonthlyCheckinController persists outcomes, reopens, and schedules '
      'notifications safely',
      () async {
        final now = DateTime(2026, 12, 6);
        final container = createContainer(now: now);
        final controller = container.read(
          monthlyCheckinControllerProvider.notifier,
        );

        await controller.completeMonth(year: 2026, month: 11);
        var row = await db.monthlyCheckinDao.getByMonth(2026, 11);
        expect(row?.outcome, 'completed');

        await controller.confirmNoExpenses(year: 2026, month: 10);
        row = await db.monthlyCheckinDao.getByMonth(2026, 10);
        expect(row?.outcome, 'no_expenses');

        // Scheduler throwing must not fail reopenMonth
        when(() => mockScheduler.scheduleAll())
            .thenThrow(Exception('plugin err'));
        await controller.reopenMonth(year: 2026, month: 11);
        expect(await db.monthlyCheckinDao.getByMonth(2026, 11), isNull);

        verify(() => mockScheduler.scheduleAll()).called(3);
      },
    );
  });
}
