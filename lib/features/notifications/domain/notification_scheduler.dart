import 'dart:io';

import 'package:deduzai/core/database/daos/app_settings_dao.dart';
import 'package:deduzai/core/database/daos/expense_dao.dart';
import 'package:deduzai/core/database/daos/monthly_checkin_dao.dart';
import 'package:deduzai/core/database/daos/receipt_dao.dart';
import 'package:deduzai/core/database/daos/recurring_expense_dao.dart';
import 'package:deduzai/core/database/providers/database_providers.dart';
import 'package:deduzai/core/database/tables/app_settings_table.dart';
import 'package:deduzai/features/monthly_checkin/domain/models/monthly_checkin_models.dart';
import 'package:deduzai/features/monthly_checkin/domain/monthly_checkin_service.dart';
import 'package:deduzai/features/notifications/data/notification_service.dart';
import 'package:deduzai/features/notifications/domain/business_day_helper.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'notification_scheduler.g.dart';

@riverpod
NotificationScheduler notificationScheduler(Ref ref) => NotificationScheduler(
  ref.watch(notificationServiceProvider),
  ref.watch(appSettingsDaoProvider),
  ref.watch(expenseDaoProvider),
  ref.watch(monthlyCheckinDaoProvider),
  ref.watch(receiptDaoProvider),
  ref.watch(recurringExpenseDaoProvider),
  const MonthlyCheckinService(),
);

class NotificationScheduler {
  NotificationScheduler(
    this._service,
    this._settings,
    this._expenseDao,
    this._monthlyCheckinDao,
    this._receiptDao,
    this._recurringExpenseDao,
    this._checkinService, {
    bool Function(String path)? fileExists,
    DateTime Function()? clock,
  }) : _fileExists = fileExists ?? _defaultFileExists,
       _clock = clock ?? DateTime.now;

  static const _monthNames = [
    'Janeiro',
    'Fevereiro',
    'Março',
    'Abril',
    'Maio',
    'Junho',
    'Julho',
    'Agosto',
    'Setembro',
    'Outubro',
    'Novembro',
    'Dezembro',
  ];

  final NotificationService _service;
  final AppSettingsDao _settings;
  final ExpenseDao _expenseDao;
  final MonthlyCheckinDao _monthlyCheckinDao;
  final ReceiptDao _receiptDao;
  final RecurringExpenseDao _recurringExpenseDao;
  final MonthlyCheckinService _checkinService;
  final bool Function(String path) _fileExists;
  final DateTime Function() _clock;

  static bool _defaultFileExists(String path) => File(path).existsSync();

  static String checkinPayload(int year, int month) =>
      'checkin:$year-${month.toString().padLeft(2, '0')}';

  static String buildCheckinReminderBody(
    MonthCheckinReport report, {
    required bool isFollowUp,
  }) {
    final monthName = _monthNames[report.month - 1];
    final recurringCount = report.pendingRecurring.length;
    final otherIssues =
        report.missingReceipts.length +
        report.missingProviderInfo.length +
        report.duplicateGroups.length;

    final recurringLabel = recurringCount == 1
        ? '1 recorrência pendente'
        : '$recurringCount recorrências pendentes';
    final issuesLabel = otherIssues == 1
        ? '1 pendência'
        : '$otherIssues pendências';

    if (isFollowUp) {
      if (recurringCount > 0 && otherIssues > 0) {
        return '$monthName ficou aberto com $recurringLabel e '
            '$issuesLabel. Feche o mês em 2 minutos.';
      }
      if (recurringCount > 0) {
        return '$monthName ainda tem $recurringLabel. '
            'Revise e feche o mês.';
      }
      if (otherIssues > 0) {
        return '$monthName tem $issuesLabel (comprovantes ou dados). '
            'Feche o mês em 2 minutos.';
      }
      return 'Que tal fechar $monthName no DeduzAí? '
          'Leve 2 minutos para manter seu IR em dia.';
    }

    if (recurringCount > 0 && otherIssues > 0) {
      return 'Feche $monthName: $recurringLabel e $issuesLabel '
          'de comprovantes ou dados.';
    }
    if (recurringCount > 0) {
      return 'Você tem $recurringLabel em $monthName. '
          'Feche o mês em 2 minutos.';
    }
    if (otherIssues > 0) {
      return 'Você tem $issuesLabel em $monthName (comprovantes ou dados). '
          'Revise e feche o mês.';
    }
    return 'Hora de fechar $monthName no DeduzAí — leve 2 minutos '
        'para manter seu IR em dia.';
  }

  Future<void> scheduleAll() async {
    final now = _clock();
    await _scheduleReminder(now);
    await _scheduleIrSeasonReminder(now);
  }

  // ── Check-in & reminder scheduling ─────────────────────────────────────

  Future<void> _scheduleReminder(DateTime now) async {
    final frequency = await _readFrequency();
    final tod = await _readTimeOfDay();
    final hour = tod.hour;

    if (frequency == ReminderFrequency.none) {
      await _service.cancelMonthlyReminder();
      await _service.cancelPriorMonthFollowup();
      return;
    }

    final currentPayload = checkinPayload(now.year, now.month);
    switch (frequency) {
      case ReminderFrequency.none:
        return;
      case ReminderFrequency.daily:
        await _service.scheduleDailyReminder(hour, payload: currentPayload);
      case ReminderFrequency.weekly:
        await _service.scheduleWeeklyReminder(hour, payload: currentPayload);
      case ReminderFrequency.monthly:
        await _scheduleCurrentMonthCheckin(now, hour);
    }

    await _schedulePriorMonthFollowupIfNeeded(now, hour);
  }

  Future<void> _scheduleCurrentMonthCheckin(DateTime now, int hour) async {
    final nextMonth = now.month == 12 ? 1 : now.month + 1;
    final nextYear = now.month == 12 ? now.year + 1 : now.year;
    final nextTrigger = BusinessDayHelper.monthlyReminderTrigger(
      nextYear,
      nextMonth,
      hour,
    );
    final nextPayload = checkinPayload(nextYear, nextMonth);
    final nextBody =
        'Hora de fechar ${_monthNames[nextMonth - 1]} no DeduzAí — '
        'leve 2 minutos para manter seu IR em dia.';

    final currentReport = await _evaluateMonth(now, now.year, now.month);
    if (currentReport.status.isUpToDate) {
      await _service.cancelMonthlyReminder();
      if (nextTrigger.isAfter(now)) {
        await _service.scheduleMonthlyReminder(
          nextTrigger,
          body: nextBody,
          payload: nextPayload,
        );
      }
      return;
    }

    final currentTrigger = BusinessDayHelper.monthlyReminderTrigger(
      now.year,
      now.month,
      hour,
    );
    final body = buildCheckinReminderBody(currentReport, isFollowUp: false);
    final payload = checkinPayload(now.year, now.month);

    if (currentTrigger.isAfter(now)) {
      await _service.scheduleMonthlyReminder(
        currentTrigger,
        body: body,
        payload: payload,
      );
      return;
    }

    final lastDayOfMonth = DateTime(now.year, now.month + 1, 0);
    if (!now.isAfter(lastDayOfMonth)) {
      final todayAtHour = DateTime(now.year, now.month, now.day, hour);
      final fireAt = now.isAfter(todayAtHour)
          ? DateTime(now.year, now.month, now.day + 1, hour)
          : todayAtHour;
      if (fireAt.isBefore(lastDayOfMonth)) {
        await _service.scheduleMonthlyReminder(
          fireAt,
          body: body,
          payload: payload,
        );
        return;
      }
    }

    if (nextTrigger.isAfter(now)) {
      await _service.scheduleMonthlyReminder(
        nextTrigger,
        body: nextBody,
        payload: nextPayload,
      );
    }
  }

  Future<void> _schedulePriorMonthFollowupIfNeeded(
    DateTime now,
    int hour,
  ) async {
    if (now.day > 5) {
      await _service.cancelPriorMonthFollowup();
      return;
    }

    final prev = MonthlyCheckinService.previousMonthOf(now.year, now.month);
    final priorReport = await _evaluateMonth(now, prev.year, prev.month);
    if (priorReport.status.isClosed) {
      await _service.cancelPriorMonthFollowup();
      return;
    }

    final firstBd = BusinessDayHelper.firstBusinessDayOfMonth(
      now.year,
      now.month,
      hour,
    );
    final DateTime fireAt;
    if (firstBd.isAfter(now)) {
      fireAt = firstBd;
    } else {
      final todayAtHour = DateTime(now.year, now.month, now.day, hour);
      fireAt = now.isAfter(todayAtHour)
          ? DateTime(now.year, now.month, now.day + 1, hour)
          : todayAtHour;
    }

    if (fireAt.year == now.year &&
        fireAt.month == now.month &&
        fireAt.day <= 5) {
      await _service.schedulePriorMonthFollowup(
        fireAt,
        body: buildCheckinReminderBody(priorReport, isFollowUp: true),
        payload: checkinPayload(prev.year, prev.month),
      );
    } else {
      await _service.cancelPriorMonthFollowup();
    }
  }

  Future<MonthCheckinReport> _evaluateMonth(
    DateTime now,
    int year,
    int month,
  ) async {
    final expenses = await _expenseDao.getByMonth(year, month);
    final expenseIds = expenses.map((e) => e.id).toList(growable: false);
    final receiptsByExpense = await _receiptDao.getReceiptsByExpenseIds(
      expenseIds,
    );
    final receiptPathsByExpenseId = <String, List<String>>{
      for (final entry in receiptsByExpense.entries)
        entry.key: entry.value.map((r) => r.localPath).toList(growable: false),
    };
    final recurringTemplates = await _recurringExpenseDao.getAll();
    final storedCheckin = await _monthlyCheckinDao.getByMonth(year, month);

    return _checkinService.evaluateMonth(
      year: year,
      month: month,
      expenses: expenses,
      receiptPathsByExpenseId: receiptPathsByExpenseId,
      recurringTemplates: recurringTemplates,
      storedCheckin: storedCheckin,
      fileExists: _fileExists,
      asOf: now,
    );
  }

  Future<ReminderFrequency> _readFrequency() async {
    final raw = await _settings.getValue(AppSettingsKeys.reminderFrequency);
    if (raw != null) {
      return ReminderFrequency.values.firstWhere(
        (f) => f.name == raw,
        orElse: () => ReminderFrequency.monthly,
      );
    }
    // Backwards compat: migrate from old monthlyReminderEnabled key.
    final legacy = await _settings.getValue(
      AppSettingsKeys.monthlyReminderEnabled,
    );
    return legacy == 'false'
        ? ReminderFrequency.none
        : ReminderFrequency.monthly;
  }

  Future<ReminderTimeOfDay> _readTimeOfDay() async {
    final raw = await _settings.getValue(AppSettingsKeys.reminderTimeOfDay);
    return ReminderTimeOfDay.values.firstWhere(
      (t) => t.name == raw,
      orElse: () => ReminderTimeOfDay.morning,
    );
  }

  // ── Spec 6.2 — IR season reminder ─────────────────────────────────────

  Future<void> _scheduleIrSeasonReminder(DateTime now) async {
    if (now.month != 3) return; // Only relevant in March.

    final lastYear = now.year - 1;
    final accessedYearRaw = await _settings.getValue(
      AppSettingsKeys.summaryLastAccessedYear,
    );

    if (accessedYearRaw == lastYear.toString()) {
      await _service.cancelIrSeasonReminder();
      return;
    }

    final march5 = DateTime(now.year, 3, 5, 9);
    final tomorrow9 = DateTime(now.year, now.month, now.day + 1, 9);
    final fireAt = now.isBefore(march5) ? march5 : tomorrow9;

    final endOfMarch = DateTime(now.year, 4);
    if (fireAt.isBefore(endOfMarch)) {
      await _service.scheduleIrSeasonReminder(fireAt, lastYear);
    }
  }
}
