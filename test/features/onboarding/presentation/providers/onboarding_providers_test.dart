import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/database/providers/database_providers.dart';
import 'package:deduzai/core/database/tables/app_settings_table.dart';
import 'package:deduzai/features/notifications/data/notification_service.dart';
import 'package:deduzai/features/notifications/domain/notification_scheduler.dart';
import 'package:deduzai/features/onboarding/presentation/providers/onboarding_providers.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockNotificationService extends Mock implements NotificationService {}

class _MockNotificationScheduler extends Mock
    implements NotificationScheduler {}

void main() {
  late AppDatabase db;
  late _MockNotificationService notificationService;
  late _MockNotificationScheduler notificationScheduler;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    notificationService = _MockNotificationService();
    notificationScheduler = _MockNotificationScheduler();

    when(
      () => notificationService.checkPermission(),
    ).thenAnswer((_) async => false);
    when(
      () => notificationService.requestPermission(),
    ).thenAnswer((_) async => true);
    when(() => notificationScheduler.scheduleAll()).thenAnswer((_) async {});
  });

  tearDown(() async {
    await db.close();
  });

  ProviderContainer createContainer() {
    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        notificationServiceProvider.overrideWithValue(notificationService),
        notificationSchedulerProvider.overrideWithValue(notificationScheduler),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  group('resolveOnboardingCompleted', () {
    test(
      'returns false on fresh install with no flag and no expenses',
      () async {
        final completed = await resolveOnboardingCompleted(
          settingsDao: db.appSettingsDao,
          expenseDao: db.expenseDao,
        );

        expect(completed, isFalse);
        expect(
          await db.appSettingsDao.getValue(AppSettingsKeys.onboardingCompleted),
          isNull,
        );
      },
    );

    test(
      'returns true when onboardingCompleted is persisted as true',
      () async {
        await db.appSettingsDao.setValue(
          AppSettingsKeys.onboardingCompleted,
          'true',
        );

        final completed = await resolveOnboardingCompleted(
          settingsDao: db.appSettingsDao,
          expenseDao: db.expenseDao,
        );

        expect(completed, isTrue);
      },
    );

    test(
      'returns false when onboardingCompleted is explicitly false',
      () async {
        await db.appSettingsDao.setValue(
          AppSettingsKeys.onboardingCompleted,
          'false',
        );

        final completed = await resolveOnboardingCompleted(
          settingsDao: db.appSettingsDao,
          expenseDao: db.expenseDao,
        );

        expect(completed, isFalse);
      },
    );

    test(
      'backfills onboardingCompleted=true on upgrade when expenses exist',
      () async {
        final now = DateTime(2026, 3, 10);
        await db.expenseDao.insertExpense(
          ExpensesCompanion.insert(
            id: 'exp-1',
            amountInCents: 15000,
            category: 'saude',
            description: 'Consulta médica',
            date: now,
            createdAt: now,
          ),
        );

        final completed = await resolveOnboardingCompleted(
          settingsDao: db.appSettingsDao,
          expenseDao: db.expenseDao,
        );

        expect(completed, isTrue);
        expect(
          await db.appSettingsDao.getValue(AppSettingsKeys.onboardingCompleted),
          'true',
        );
      },
    );
  });

  group('OnboardingController', () {
    test(
      'completeOnboarding persists true and updates controller state',
      () async {
        final container = createContainer();

        expect(
          await container.read(onboardingControllerProvider.future),
          isFalse,
        );

        await container
            .read(onboardingControllerProvider.notifier)
            .completeOnboarding();

        expect(
          await db.appSettingsDao.getValue(AppSettingsKeys.onboardingCompleted),
          'true',
        );
        expect(container.read(onboardingControllerProvider).value, isTrue);
      },
    );

    test(
      'saveReminderPreferences persists, requests permission, and schedules '
      'when active frequency is chosen',
      () async {
        final container = createContainer();
        await container.read(onboardingControllerProvider.future);

        await container
            .read(onboardingControllerProvider.notifier)
            .saveReminderPreferences(
              frequency: ReminderFrequency.weekly,
              timeOfDay: ReminderTimeOfDay.evening,
            );

        expect(
          await db.appSettingsDao.getValue(AppSettingsKeys.reminderFrequency),
          'weekly',
        );
        expect(
          await db.appSettingsDao.getValue(AppSettingsKeys.reminderTimeOfDay),
          'evening',
        );
        verify(() => notificationService.checkPermission()).called(1);
        verify(() => notificationService.requestPermission()).called(1);
        verify(() => notificationScheduler.scheduleAll()).called(1);
      },
    );

    test(
      'saveReminderPreferences does not block or throw when permission denied',
      () async {
        when(
          () => notificationService.requestPermission(),
        ).thenAnswer((_) async => false);

        final container = createContainer();
        await container.read(onboardingControllerProvider.future);

        await container
            .read(onboardingControllerProvider.notifier)
            .saveReminderPreferences(
              frequency: ReminderFrequency.daily,
              timeOfDay: ReminderTimeOfDay.afternoon,
            );

        expect(
          await db.appSettingsDao.getValue(AppSettingsKeys.reminderFrequency),
          'daily',
        );
        expect(
          await db.appSettingsDao.getValue(AppSettingsKeys.reminderTimeOfDay),
          'afternoon',
        );
        verify(() => notificationService.requestPermission()).called(1);
        verifyNever(() => notificationScheduler.scheduleAll());
      },
    );

    test(
      'saveReminderPreferences skips permission request when frequency is none',
      () async {
        final container = createContainer();
        await container.read(onboardingControllerProvider.future);

        await container
            .read(onboardingControllerProvider.notifier)
            .saveReminderPreferences(
              frequency: ReminderFrequency.none,
              timeOfDay: ReminderTimeOfDay.morning,
            );

        expect(
          await db.appSettingsDao.getValue(AppSettingsKeys.reminderFrequency),
          'none',
        );
        verifyNever(() => notificationService.checkPermission());
        verifyNever(() => notificationService.requestPermission());
        verify(() => notificationScheduler.scheduleAll()).called(1);
      },
    );
  });
}
