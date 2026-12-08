import 'package:deduzai/features/notifications/data/notification_service.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

class MockFlutterLocalNotificationsPlugin extends Mock
    implements FlutterLocalNotificationsPlugin {}

void main() {
  setUpAll(() {
    tz_data.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('America/Sao_Paulo'));
    registerFallbackValue(tz.TZDateTime.now(tz.local));
    registerFallbackValue(const NotificationDetails());
    registerFallbackValue(AndroidScheduleMode.inexactAllowWhileIdle);
  });

  group('NotificationService.scheduleMonthlyReminder', () {
    late MockFlutterLocalNotificationsPlugin mockPlugin;
    late NotificationService service;

    setUp(() {
      mockPlugin = MockFlutterLocalNotificationsPlugin();
      service = NotificationService.withPlugin(mockPlugin);

      when(() => mockPlugin.cancel(id: any(named: 'id')))
          .thenAnswer((_) async {});
      when(
        () => mockPlugin.zonedSchedule(
          id: any(named: 'id'),
          title: any(named: 'title'),
          body: any(named: 'body'),
          scheduledDate: any(named: 'scheduledDate'),
          notificationDetails: any(named: 'notificationDetails'),
          androidScheduleMode: any(named: 'androidScheduleMode'),
          matchDateTimeComponents: any(named: 'matchDateTimeComponents'),
          payload: any(named: 'payload'),
        ),
      ).thenAnswer((_) async {});
    });

    test('schedules monthly reminder citing only deductible IRPF expenses',
        () async {
      final fireAt = DateTime(2026, 5, 28, 8);

      await service.scheduleMonthlyReminder(fireAt);

      final captured = verify(
        () => mockPlugin.zonedSchedule(
          id: 1001,
          title: 'DeduzAí',
          body: captureAny(named: 'body'),
          scheduledDate: any(named: 'scheduledDate'),
          notificationDetails: any(named: 'notificationDetails'),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        ),
      ).captured;

      final body = captured.single as String;
      expect(
        body,
        'Você registrou gastos dedutíveis este mês? '
        'Não esqueça consultas, exames e terapia.',
      );
      expect(body.toLowerCase(), isNot(contains('remédio')));
      expect(body.toLowerCase(), isNot(contains('farmácia')));
    });

    test('schedules monthly reminder with custom contextual body and payload',
        () async {
      final fireAt = DateTime(2026, 11, 26, 8);

      await service.scheduleMonthlyReminder(
        fireAt,
        body: 'Você tem 2 pendências em Novembro.',
        payload: 'checkin:2026-11',
      );

      verify(
        () => mockPlugin.zonedSchedule(
          id: 1001,
          title: 'DeduzAí',
          body: 'Você tem 2 pendências em Novembro.',
          scheduledDate: any(named: 'scheduledDate'),
          notificationDetails: any(named: 'notificationDetails'),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          payload: 'checkin:2026-11',
        ),
      ).called(1);
    });

    test(
      'schedulePriorMonthFollowup uses ID 1003 and cancelPriorMonthFollowup '
      'cancels it',
      () async {
      final fireAt = DateTime(2026, 12, 1, 8);

      await service.schedulePriorMonthFollowup(
        fireAt,
        body: 'Novembro ficou aberto.',
        payload: 'checkin:2026-11',
      );

      verify(() => mockPlugin.cancel(id: 1003)).called(1);
      verify(
        () => mockPlugin.zonedSchedule(
          id: 1003,
          title: 'DeduzAí',
          body: 'Novembro ficou aberto.',
          scheduledDate: any(named: 'scheduledDate'),
          notificationDetails: any(named: 'notificationDetails'),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          payload: 'checkin:2026-11',
        ),
      ).called(1);

      await service.cancelPriorMonthFollowup();
      verify(() => mockPlugin.cancel(id: 1003)).called(1);
    });
  });
}
