import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/database/daos/app_settings_dao.dart';
import 'package:deduzai/core/database/daos/expense_dao.dart';
import 'package:deduzai/core/database/daos/monthly_checkin_dao.dart';
import 'package:deduzai/core/database/daos/receipt_dao.dart';
import 'package:deduzai/core/database/daos/recurring_expense_dao.dart';
import 'package:deduzai/core/database/tables/app_settings_table.dart';
import 'package:deduzai/core/domain/models/category.dart';
import 'package:deduzai/core/domain/models/recurrence_frequency.dart';
import 'package:deduzai/features/monthly_checkin/domain/monthly_checkin_service.dart';
import 'package:deduzai/features/notifications/data/notification_service.dart';
import 'package:deduzai/features/notifications/domain/business_day_helper.dart';
import 'package:deduzai/features/notifications/domain/notification_scheduler.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockNotificationService extends Mock implements NotificationService {}

class MockAppSettingsDao extends Mock implements AppSettingsDao {}

class MockExpenseDao extends Mock implements ExpenseDao {}

class MockMonthlyCheckinDao extends Mock implements MonthlyCheckinDao {}

class MockReceiptDao extends Mock implements ReceiptDao {}

class MockRecurringExpenseDao extends Mock implements RecurringExpenseDao {}

void main() {
  late MockNotificationService mockService;
  late MockAppSettingsDao mockSettings;
  late MockExpenseDao mockExpenseDao;
  late MockMonthlyCheckinDao mockCheckinDao;
  late MockReceiptDao mockReceiptDao;
  late MockRecurringExpenseDao mockRecurringDao;

  setUp(() {
    mockService = MockNotificationService();
    mockSettings = MockAppSettingsDao();
    mockExpenseDao = MockExpenseDao();
    mockCheckinDao = MockMonthlyCheckinDao();
    mockReceiptDao = MockReceiptDao();
    mockRecurringDao = MockRecurringExpenseDao();

    when(() => mockService.cancelMonthlyReminder()).thenAnswer((_) async {});
    when(() => mockService.cancelPriorMonthFollowup())
        .thenAnswer((_) async {});
    when(
      () => mockService.scheduleDailyReminder(
        any(),
        payload: any(named: 'payload'),
      ),
    ).thenAnswer((_) async {});
    when(
      () => mockService.scheduleWeeklyReminder(
        any(),
        payload: any(named: 'payload'),
      ),
    ).thenAnswer((_) async {});
    when(
      () => mockService.scheduleMonthlyReminder(
        any(),
        body: any(named: 'body'),
        payload: any(named: 'payload'),
      ),
    ).thenAnswer((_) async {});
    when(
      () => mockService.schedulePriorMonthFollowup(
        any(),
        body: any(named: 'body'),
        payload: any(named: 'payload'),
      ),
    ).thenAnswer((_) async {});
    when(() => mockService.scheduleIrSeasonReminder(any(), any()))
        .thenAnswer((_) async {});
    when(() => mockService.cancelIrSeasonReminder()).thenAnswer((_) async {});

    when(() => mockSettings.getValue(any())).thenAnswer((_) async => null);
    when(() => mockExpenseDao.getByMonth(any(), any()))
        .thenAnswer((_) async => const []);
    when(() => mockReceiptDao.getReceiptsByExpenseIds(any()))
        .thenAnswer((_) async => const {});
    when(() => mockRecurringDao.getAll()).thenAnswer((_) async => const []);
    when(() => mockCheckinDao.getByMonth(any(), any()))
        .thenAnswer((_) async => null);
  });

  NotificationScheduler makeScheduler(
    DateTime now, {
    bool Function(String path)? fileExists,
  }) {
    return NotificationScheduler(
      mockService,
      mockSettings,
      mockExpenseDao,
      mockCheckinDao,
      mockReceiptDao,
      mockRecurringDao,
      const MonthlyCheckinService(),
      fileExists: fileExists ?? (_) => true,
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

  Expense makeExpense(
    String id,
    DateTime date, {
    String? receiptPath = '/r/ok.jpg',
  }) {
    return Expense(
      id: id,
      date: date,
      category: DeductionCategory.saude.name,
      amountInCents: 20000,
      description: 'Consulta',
      cnpj: '11222333000181',
      beneficiario: 'Clínica',
      receiptPath: receiptPath,
      origem: 'MANUAL',
      createdAt: date,
    );
  }

  MonthlyCheckin makeCheckin(int year, int month, String outcome) {
    final ts = DateTime(year, month, 28);
    return MonthlyCheckin(
      year: year,
      month: month,
      outcome: outcome,
      completedAt: ts,
      updatedAt: ts,
    );
  }

  group('NotificationScheduler frequency and time-of-day modes', () {
    test('none frequency cancels monthly reminder and prior-month follow-up',
        () async {
      stubSettings(frequency: ReminderFrequency.none.name);

      await makeScheduler(DateTime(2025, 5, 2, 10)).scheduleAll();

      verify(() => mockService.cancelMonthlyReminder()).called(1);
      verify(() => mockService.cancelPriorMonthFollowup()).called(1);
      verifyNever(
        () => mockService.scheduleDailyReminder(
          any(),
          payload: any(named: 'payload'),
        ),
      );
      verifyNever(
        () => mockService.scheduleWeeklyReminder(
          any(),
          payload: any(named: 'payload'),
        ),
      );
      verifyNever(
        () => mockService.scheduleMonthlyReminder(
          any(),
          body: any(named: 'body'),
          payload: any(named: 'payload'),
        ),
      );
    });

    test('daily frequency maps morning/afternoon/evening hours with payload',
        () async {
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

        verify(
          () => mockService.scheduleDailyReminder(
            expectedHour,
            payload: 'checkin:2025-05',
          ),
        ).called(1);
      }
    });

    test('weekly frequency schedules with chosen hour and payload', () async {
      stubSettings(
        frequency: ReminderFrequency.weekly.name,
        timeOfDay: ReminderTimeOfDay.evening.name,
      );

      await makeScheduler(DateTime(2025, 5, 10, 10)).scheduleAll();

      verify(
        () => mockService.scheduleWeeklyReminder(
          20,
          payload: 'checkin:2025-05',
        ),
      ).called(1);
    });

    test('legacy monthlyReminderEnabled fallback disables when false',
        () async {
      stubSettings(legacyMonthlyEnabled: 'false');

      await makeScheduler(DateTime(2025, 5, 10, 10)).scheduleAll();

      verify(() => mockService.cancelMonthlyReminder()).called(1);
      verify(() => mockService.cancelPriorMonthFollowup()).called(1);
    });

    test('defaults to monthly morning when no settings keys are stored',
        () async {
      stubSettings();

      await makeScheduler(DateTime(2025, 5, 10, 10)).scheduleAll();

      final expected = BusinessDayHelper.monthlyReminderTrigger(2025, 5);
      verify(
        () => mockService.scheduleMonthlyReminder(
          expected,
          body: any(named: 'body'),
          payload: 'checkin:2025-05',
        ),
      ).called(1);
    });
  });

  group('NotificationScheduler check-in aware monthly rules', () {
    test(
      'keeps D-2 reminder active when expenses exist but month is unclosed '
      'and includes contextual pending counts',
      () async {
        stubSettings(
          frequency: ReminderFrequency.monthly.name,
          timeOfDay: ReminderTimeOfDay.morning.name,
        );
        when(() => mockExpenseDao.getByMonth(2026, 11)).thenAnswer(
          (_) async => [
            makeExpense('e1', DateTime(2026, 11, 5), receiptPath: null),
          ],
        );
        when(() => mockRecurringDao.getAll()).thenAnswer(
          (_) async => [
            RecurringExpense(
              id: 'r1',
              description: 'Plano',
              amountInCents: 50000,
              category: DeductionCategory.saude.name,
              frequency: RecurrenceFrequency.mensal.value,
              dayOfMonth: 10,
              referenceDate: DateTime(2026, 1, 10),
              nextDueDate: DateTime(2026, 11, 10),
              isActive: true,
              createdAt: DateTime(2026, 1, 10),
            ),
          ],
        );

        await makeScheduler(DateTime(2026, 11, 20, 9)).scheduleAll();

        final captured = verify(
          () => mockService.scheduleMonthlyReminder(
            BusinessDayHelper.monthlyReminderTrigger(2026, 11),
            body: captureAny(named: 'body'),
            payload: 'checkin:2026-11',
          ),
        ).captured;

        final body = captured.single as String;
        expect(body, contains('1 recorrência pendente'));
        expect(body, contains('1 pendência'));
        expect(body, contains('Novembro'));
        verifyNever(() => mockService.cancelMonthlyReminder());
      },
    );

    test(
      'cancels current month D-2 reminder and schedules next month when '
      'current month is closed cleanly',
      () async {
        stubSettings(
          frequency: ReminderFrequency.monthly.name,
          timeOfDay: ReminderTimeOfDay.morning.name,
        );
        when(() => mockExpenseDao.getByMonth(2025, 5)).thenAnswer(
          (_) async => [makeExpense('e1', DateTime(2025, 5, 5))],
        );
        when(() => mockCheckinDao.getByMonth(2025, 5)).thenAnswer(
          (_) async => makeCheckin(2025, 5, 'completed'),
        );

        await makeScheduler(DateTime(2025, 5, 28, 10)).scheduleAll();

        verify(() => mockService.cancelMonthlyReminder()).called(1);
        final nextTrigger = BusinessDayHelper.monthlyReminderTrigger(2025, 6);
        verify(
          () => mockService.scheduleMonthlyReminder(
            nextTrigger,
            body: any(named: 'body'),
            payload: 'checkin:2025-06',
          ),
        ).called(1);
      },
    );

    test(
      'post-D-2 unclosed month schedules catch-up before chosen hour today',
      () async {
        stubSettings(
          frequency: ReminderFrequency.monthly.name,
          timeOfDay: ReminderTimeOfDay.afternoon.name,
        );

        await makeScheduler(DateTime(2025, 5, 29, 9)).scheduleAll();

        verify(
          () => mockService.scheduleMonthlyReminder(
            DateTime(2025, 5, 29, 13),
            body: any(named: 'body'),
            payload: 'checkin:2025-05',
          ),
        ).called(1);
      },
    );

    test(
      'post-D-2 past lastDayOfMonth midnight skips catch-up and rolls over '
      'to next year in December',
      () async {
        stubSettings(
          frequency: ReminderFrequency.monthly.name,
          timeOfDay: ReminderTimeOfDay.morning.name,
        );

        await makeScheduler(DateTime(2025, 12, 31, 10)).scheduleAll();

        final janTrigger = BusinessDayHelper.monthlyReminderTrigger(2026, 1);
        verify(
          () => mockService.scheduleMonthlyReminder(
            janTrigger,
            body: any(named: 'body'),
            payload: 'checkin:2026-01',
          ),
        ).called(1);
      },
    );
  });

  group('NotificationScheduler prior-month follow-up (ID 1003)', () {
    test(
      'schedules follow-up on days 1-5 across Dec -> Jan rollover when prior '
      'month is unclosed',
      () async {
        stubSettings(
          frequency: ReminderFrequency.monthly.name,
          timeOfDay: ReminderTimeOfDay.morning.name,
        );
        // 2027-01-01 10:00 (after 08:00 first BD) -> catch-up 2027-01-02 08:00
        await makeScheduler(DateTime(2027, 1, 1, 10)).scheduleAll();

        verify(
          () => mockService.schedulePriorMonthFollowup(
            DateTime(2027, 1, 2, 8),
            body: any(named: 'body'),
            payload: 'checkin:2026-12',
          ),
        ).called(1);
      },
    );

    test(
      'schedules follow-up for first business day when day 1 is weekend',
      () async {
        stubSettings(
          frequency: ReminderFrequency.monthly.name,
          timeOfDay: ReminderTimeOfDay.morning.name,
        );
        // 2026-08-01 is Saturday -> first BD is Monday 2026-08-03 08:00
        await makeScheduler(DateTime(2026, 8, 1, 10)).scheduleAll();

        verify(
          () => mockService.schedulePriorMonthFollowup(
            DateTime(2026, 8, 3, 8),
            body: any(named: 'body'),
            payload: 'checkin:2026-07',
          ),
        ).called(1);
      },
    );

    test('cancels follow-up when prior month is already closed', () async {
      stubSettings(
        frequency: ReminderFrequency.monthly.name,
        timeOfDay: ReminderTimeOfDay.morning.name,
      );
      when(() => mockCheckinDao.getByMonth(2026, 12)).thenAnswer(
        (_) async => makeCheckin(2026, 12, 'no_expenses'),
      );

      await makeScheduler(DateTime(2027, 1, 2, 10)).scheduleAll();

      verify(() => mockService.cancelPriorMonthFollowup()).called(1);
      verifyNever(
        () => mockService.schedulePriorMonthFollowup(
          any(),
          body: any(named: 'body'),
          payload: any(named: 'payload'),
        ),
      );
    });

    test('cancels follow-up after day 5 of the month', () async {
      stubSettings(
        frequency: ReminderFrequency.monthly.name,
        timeOfDay: ReminderTimeOfDay.morning.name,
      );

      await makeScheduler(DateTime(2026, 12, 6, 10)).scheduleAll();

      verify(() => mockService.cancelPriorMonthFollowup()).called(1);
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
