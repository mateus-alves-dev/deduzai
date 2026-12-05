import 'package:deduzai/core/database/daos/app_settings_dao.dart';
import 'package:deduzai/core/database/daos/expense_dao.dart';
import 'package:deduzai/core/database/providers/database_providers.dart';
import 'package:deduzai/core/database/tables/app_settings_table.dart';
import 'package:deduzai/features/notifications/data/notification_service.dart';
import 'package:deduzai/features/notifications/domain/notification_scheduler.dart';
import 'package:deduzai/features/notifications/presentation/providers/notification_providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'onboarding_providers.g.dart';

/// Determines whether initial onboarding has already been completed.
///
/// For upgrades from earlier app versions where
/// [AppSettingsKeys.onboardingCompleted] was never written, automatically
/// backfills `'true'` if at least one expense already exists in local storage.
Future<bool> resolveOnboardingCompleted({
  required AppSettingsDao settingsDao,
  required ExpenseDao expenseDao,
}) async {
  final raw = await settingsDao.getValue(AppSettingsKeys.onboardingCompleted);
  if (raw == 'true') return true;
  if (raw == 'false') return false;

  if (await expenseDao.hasExpenseHistory()) {
    await settingsDao.setValue(AppSettingsKeys.onboardingCompleted, 'true');
    return true;
  }

  return false;
}

/// Preloaded onboarding completion flag injected at bootstrap before `runApp`
/// so the router opens directly on `/onboarding` or `/expenses` without flash.
@Riverpod(keepAlive: true)
bool initialOnboardingCompleted(Ref ref) => true;

/// Manages onboarding completion persistence and step 2 reminder configuration.
@Riverpod(keepAlive: true)
class OnboardingController extends _$OnboardingController {
  @override
  Future<bool> build() async {
    final settingsDao = ref.watch(appSettingsDaoProvider);
    final expenseDao = ref.watch(expenseDaoProvider);
    return resolveOnboardingCompleted(
      settingsDao: settingsDao,
      expenseDao: expenseDao,
    );
  }

  /// Marks onboarding as completed in [AppSettingsKeys.onboardingCompleted].
  Future<void> completeOnboarding() async {
    final settingsDao = ref.read(appSettingsDaoProvider);
    await settingsDao.setValue(AppSettingsKeys.onboardingCompleted, 'true');
    if (!ref.mounted) return;
    state = const AsyncData(true);
  }

  /// Persists reminder preferences chosen in onboarding step 2, requests OS
  /// notification permission when an active frequency is selected (without
  /// blocking on denial), reschedules/cancels notifications, and refreshes
  /// notification providers.
  Future<void> saveReminderPreferences({
    required ReminderFrequency frequency,
    required ReminderTimeOfDay timeOfDay,
  }) async {
    final settingsDao = ref.read(appSettingsDaoProvider);
    await settingsDao.transaction(() async {
      await settingsDao.setValue(
        AppSettingsKeys.reminderFrequency,
        frequency.name,
      );
      await settingsDao.setValue(
        AppSettingsKeys.reminderTimeOfDay,
        timeOfDay.name,
      );
    });

    if (!ref.mounted) return;
    var shouldSchedule = true;
    if (frequency != ReminderFrequency.none) {
      final notificationService = ref.read(notificationServiceProvider);
      shouldSchedule =
          await notificationService.checkPermission() ||
          await notificationService.requestPermission();
    }

    if (!ref.mounted) return;
    if (shouldSchedule) {
      await ref.read(notificationSchedulerProvider).scheduleAll();
    }

    if (!ref.mounted) return;
    ref
      ..invalidate(reminderFrequencyProvider)
      ..invalidate(reminderTimeOfDayProvider)
      ..invalidate(notificationPermissionGrantedProvider)
      ..invalidate(notificationBannerShouldShowProvider);
  }
}
