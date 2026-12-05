import 'package:deduzai/core/database/daos/app_settings_dao.dart';
import 'package:deduzai/core/database/daos/expense_dao.dart';
import 'package:deduzai/core/database/tables/app_settings_table.dart';
import 'package:deduzai/features/notifications/data/notification_service.dart';
import 'package:deduzai/features/notifications/domain/business_day_helper.dart';
import 'package:deduzai/features/notifications/domain/notification_scheduler.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockNotificationService extends Mock implements NotificationService {}

class MockAppSettingsDao extends Mock implements AppSettingsDao {}

class MockExpenseDao extends Mock implements ExpenseDao {}

void main() {
  late MockNotificationService mockService;
  late MockAppSettingsDao mockSettings;
  late MockExpenseDao mockExpenseDao;

  setUp(() {
    mockService = MockNotificationService();
    mockSettings = MockAppSettingsDao();
    mockExpenseDao = MockExpenseDao();

    when(() => mockService.cancelMonthlyReminder()).thenAnswer((_) async {});
    when(() => mockService.scheduleDailyReminder(any()))
        .thenAnswer((_) async {});
    when(() => mockService.scheduleWeeklyReminder(any()))
        .thenAnswer((_) async {});
    when(() => mockService.scheduleMonthlyReminder(any()))
        .thenAnswer((_) async {});
    when(() => mockService.scheduleIrSeasonReminder(any(), any()))
        .thenAnswer((_) async {});
    when(() => mockService.cancelIrSeasonReminder()).thenAnswer((_) async {});
    when(() => mockSettings.getValue(any())).thenAnswer((_) async => null);
    when(() => mockExpenseDao.countExpensesInMonth(any(), any()))
        .thenAnswer((_) async => 0);
  });

  NotificationScheduler makeScheduler(DateTime now) {
    return NotificationScheduler(
      mockService,
      mockSettings,
      mockExpenseDao,
      clock: () => now,
    );
  }

  void stubSettings({
    String? frequency,
    String? timeOfDay,
    String? legacyMonthlyEnabled,
    String? summaryLastAccessedYear,
  }) {
    when(() => mockSettings.getValue(AppSettingsKeys.reminderFrequency))
        .thenAnswer((_) async => frequency);
    when(() => mockSettings.getValue(AppSettingsKeys.reminderTimeOfDay))
        .thenAnswer((_) async => timeOfDay);
    when(() => mockSettings.getValue(AppSettingsKeys.monthlyReminderEnabled))
        .thenAnswer((_) async => legacyMonthlyEnabled);
    when(() => mockSettings.getValue(AppSettingsKeys.summaryLastAccessedYear))
        .thenAnswer((_) async => summaryLastAccessedYear);
  }

  group('NotificationScheduler frequency and time-of-day modes', () {
    test('none frequency cancels monthly reminder', () async {
      stubSettings(frequency: ReminderFrequency.none.name);

      await makeScheduler(DateTime(2025, 5, 10, 10)).scheduleAll();

      verify(() => mockService.cancelMonthlyReminder()).called(1);
      verifyNever(() => mockService.scheduleDailyReminder(any()));
      verifyNever(() => mockService.scheduleWeeklyReminder(any()));
      verifyNever(() => mockService.scheduleMonthlyReminder(any()));
    });

    test('daily frequency maps morning/afternoon/evening hours', () async {
      for (final (tod, expectedHour) in [
        (ReminderTimeOfDay.morning, 8),
        (ReminderTimeOfDay.afternoon, 13),
        (ReminderTimeOfDay.evening, 20),
      ]) {
        clearInteractions(mockService);
        stubSettings(
          frequency: ReminderFrequency.daily.name,
          timeOfDay: tod.name,
        );

        await makeScheduler(DateTime(2025, 5, 10, 10)).scheduleAll();

        verify(() => mockService.scheduleDailyReminder(expectedHour)).called(1);
      }
    });

    test('weekly frequency schedules with chosen hour', () async {
      stubSettings(
        frequency: ReminderFrequency.weekly.name,
        timeOfDay: ReminderTimeOfDay.evening.name,
      );

      await makeScheduler(DateTime(2025, 5, 10, 10)).scheduleAll();

      verify(() => mockService.scheduleWeeklyReminder(20)).called(1);
    });

    test('legacy monthlyReminderEnabled fallback disables when false',
        () async {
      stubSettings(legacyMonthlyEnabled: 'false');

      await makeScheduler(DateTime(2025, 5, 10, 10)).scheduleAll();

      verify(() => mockService.cancelMonthlyReminder()).called(1);
      verifyNever(() => mockService.scheduleMonthlyReminder(any()));
    });

    test('defaults to monthly morning when no settings keys are stored',
        () async {
      stubSettings();

      await makeScheduler(DateTime(2025, 5, 10, 10)).scheduleAll();

      final expected = BusinessDayHelper.monthlyReminderTrigger(2025, 5);
      verify(() => mockService.scheduleMonthlyReminder(expected)).called(1);
    });
  });

  group('NotificationScheduler monthly trigger branches', () {
    test('pre-D-2 trigger schedules current month and does not query expenses',
        () async {
      // May 2025 D-2 trigger is Wed May 28 at 08:00.
      stubSettings(
        frequency: ReminderFrequency.monthly.name,
        timeOfDay: ReminderTimeOfDay.morning.name,
      );

      await makeScheduler(DateTime(2025, 5, 20, 9)).scheduleAll();

      verify(
        () => mockService.scheduleMonthlyReminder(DateTime(2025, 5, 28, 8)),
      ).called(1);
      verifyNever(() => mockExpenseDao.countExpensesInMonth(any(), any()));
    });

    test(
      'post-D-2 with expenses cancels current reminder and pre-schedules next',
      () async {
        // May 2025 D-2 trigger: May 28 08:00. Now: May 28 10:00.
        stubSettings(
          frequency: ReminderFrequency.monthly.name,
          timeOfDay: ReminderTimeOfDay.morning.name,
        );
        when(() => mockExpenseDao.countExpensesInMonth(2025, 5))
            .thenAnswer((_) async => 3);

        await makeScheduler(DateTime(2025, 5, 28, 10)).scheduleAll();

        verify(() => mockService.cancelMonthlyReminder()).called(1);
        final nextTrigger =
            BusinessDayHelper.monthlyReminderTrigger(2025, 6);
        verify(() => mockService.scheduleMonthlyReminder(nextTrigger))
            .called(1);
      },
    );

    test(
      'post-D-2 with zero expenses before chosen hour schedules today at hour '
      'and pre-schedules next month',
      () async {
        // May 2025 D-2 at 13:00 is May 28 13:00.
        // Now: May 29 09:00 (before 13h).
        stubSettings(
          frequency: ReminderFrequency.monthly.name,
          timeOfDay: ReminderTimeOfDay.afternoon.name,
        );
        when(() => mockExpenseDao.countExpensesInMonth(2025, 5))
            .thenAnswer((_) async => 0);

        await makeScheduler(DateTime(2025, 5, 29, 9)).scheduleAll();

        final nextTrigger =
            BusinessDayHelper.monthlyReminderTrigger(2025, 6, 13);
        verifyInOrder([
          () => mockService.scheduleMonthlyReminder(
                DateTime(2025, 5, 29, 13),
              ),
          () => mockService.scheduleMonthlyReminder(nextTrigger),
        ]);
      },
    );

    test(
      'post-D-2 with zero expenses after chosen hour schedules tomorrow '
      'when still before lastDayOfMonth',
      () async {
        // May 2025 D-2 at 08:00 is May 28 08:00. Now: May 28 10:00 (after 8h).
        // Tomorrow is May 29 08:00, before lastDayOfMonth (May 31 00:00).
        stubSettings(
          frequency: ReminderFrequency.monthly.name,
          timeOfDay: ReminderTimeOfDay.morning.name,
        );
        when(() => mockExpenseDao.countExpensesInMonth(2025, 5))
            .thenAnswer((_) async => 0);

        await makeScheduler(DateTime(2025, 5, 28, 10)).scheduleAll();

        final nextTrigger =
            BusinessDayHelper.monthlyReminderTrigger(2025, 6);
        verifyInOrder([
          () => mockService.scheduleMonthlyReminder(
                DateTime(2025, 5, 29, 8),
              ),
          () => mockService.scheduleMonthlyReminder(nextTrigger),
        ]);
      },
    );

    test(
      'post-D-2 past lastDayOfMonth midnight skips catch-up and pre-schedules '
      'next month',
      () async {
        // May 31 at 10:00 is after DateTime(2025, 5, 31) (midnight).
        stubSettings(
          frequency: ReminderFrequency.monthly.name,
          timeOfDay: ReminderTimeOfDay.morning.name,
        );

        await makeScheduler(DateTime(2025, 5, 31, 10)).scheduleAll();

        verifyNever(() => mockExpenseDao.countExpensesInMonth(any(), any()));
        final nextTrigger =
            BusinessDayHelper.monthlyReminderTrigger(2025, 6);
        verify(() => mockService.scheduleMonthlyReminder(nextTrigger))
            .called(1);
      },
    );

    test('December post-trigger rolls over to pre-schedule January next year',
        () async {
      // Dec 2025: last BD is Wed Dec 31 -> D-2 is Mon Dec 29 08:00.
      // Now: Dec 30 10:00 with expenses recorded.
      stubSettings(
        frequency: ReminderFrequency.monthly.name,
        timeOfDay: ReminderTimeOfDay.morning.name,
      );
      when(() => mockExpenseDao.countExpensesInMonth(2025, 12))
          .thenAnswer((_) async => 1);

      await makeScheduler(DateTime(2025, 12, 30, 10)).scheduleAll();

      verify(() => mockService.cancelMonthlyReminder()).called(1);
      final janNextTrigger =
          BusinessDayHelper.monthlyReminderTrigger(2026, 1);
      verify(() => mockService.scheduleMonthlyReminder(janNextTrigger))
          .called(1);
    });
  });

  group('NotificationScheduler March IR-season rules', () {
    test('does nothing for IR season outside March', () async {
      stubSettings(frequency: ReminderFrequency.none.name);

      await makeScheduler(DateTime(2025, 4, 10, 10)).scheduleAll();

      verifyNever(() => mockService.scheduleIrSeasonReminder(any(), any()));
      verifyNever(() => mockService.cancelIrSeasonReminder());
    });

    test('cancels IR reminder in March if previous year summary was accessed',
        () async {
      stubSettings(
        frequency: ReminderFrequency.none.name,
        summaryLastAccessedYear: '2024',
      );

      await makeScheduler(DateTime(2025, 3, 10, 10)).scheduleAll();

      verify(() => mockService.cancelIrSeasonReminder()).called(1);
      verifyNever(() => mockService.scheduleIrSeasonReminder(any(), any()));
    });

    test('before March 5 09:00 schedules IR reminder for March 5 09:00',
        () async {
      stubSettings(frequency: ReminderFrequency.none.name);

      await makeScheduler(DateTime(2025, 3, 2, 10)).scheduleAll();

      verify(
        () => mockService.scheduleIrSeasonReminder(
          DateTime(2025, 3, 5, 9),
          2024,
        ),
      ).called(1);
    });

    test('on/after March 5 09:00 schedules IR reminder for tomorrow 09:00',
        () async {
      stubSettings(frequency: ReminderFrequency.none.name);

      await makeScheduler(DateTime(2025, 3, 15, 14)).scheduleAll();

      verify(
        () => mockService.scheduleIrSeasonReminder(
          DateTime(2025, 3, 16, 9),
          2024,
        ),
      ).called(1);
    });

    test('on March 31 does not schedule past end of March', () async {
      stubSettings(frequency: ReminderFrequency.none.name);

      await makeScheduler(DateTime(2025, 3, 31, 10)).scheduleAll();

      verifyNever(() => mockService.scheduleIrSeasonReminder(any(), any()));
      verifyNever(() => mockService.cancelIrSeasonReminder());
    });
  });
}
