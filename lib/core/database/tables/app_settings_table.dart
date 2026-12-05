import 'package:drift/drift.dart';

class AppSettings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

abstract final class AppSettingsKeys {
  static const monthlyReminderEnabled = 'monthly_reminder_enabled';
  static const bannerDismissedAt = 'banner_dismissed_at';
  static const summaryLastAccessedYear = 'summary_last_accessed_year';
  static const reminderFrequency = 'reminder_frequency';
  static const reminderTimeOfDay = 'reminder_time_of_day';
  static const themeMode = 'theme_mode';
  static const lastBackupAt = 'last_backup_at';
  static const biometricLockEnabled = 'biometric_lock_enabled';
  static const biometricGracePeriod = 'biometric_grace_period';
  static const onboardingCompleted = 'onboarding_completed';

  /// Key for gross annual income in centavos, per fiscal year.
  static String grossAnnualIncome(int year) => 'gross_annual_income_$year';
}

enum ReminderFrequency { none, daily, weekly, monthly }

extension ReminderFrequencyX on ReminderFrequency {
  String get label => switch (this) {
        ReminderFrequency.none => 'Desativado',
        ReminderFrequency.daily => 'Diário',
        ReminderFrequency.weekly => 'Semanal',
        ReminderFrequency.monthly => 'Mensal',
      };
}

enum ReminderTimeOfDay { morning, afternoon, evening }

extension ReminderTimeOfDayX on ReminderTimeOfDay {
  int get hour => switch (this) {
        ReminderTimeOfDay.morning => 8,
        ReminderTimeOfDay.afternoon => 13,
        ReminderTimeOfDay.evening => 20,
      };

  String get label => switch (this) {
        ReminderTimeOfDay.morning => 'Manhã 8h',
        ReminderTimeOfDay.afternoon => 'Tarde 13h',
        ReminderTimeOfDay.evening => 'Noite 20h',
      };
}

enum BiometricGracePeriod { immediate, oneMinute, fiveMinutes }

extension BiometricGracePeriodX on BiometricGracePeriod {
  Duration get duration => switch (this) {
        BiometricGracePeriod.immediate => Duration.zero,
        BiometricGracePeriod.oneMinute => const Duration(minutes: 1),
        BiometricGracePeriod.fiveMinutes => const Duration(minutes: 5),
      };

  String get label => switch (this) {
        BiometricGracePeriod.immediate => 'Imediato',
        BiometricGracePeriod.oneMinute => '1 min',
        BiometricGracePeriod.fiveMinutes => '5 min',
      };
}
