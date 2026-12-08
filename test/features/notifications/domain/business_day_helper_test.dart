import 'package:deduzai/features/notifications/domain/business_day_helper.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('BusinessDayHelper.lastBusinessDayOfMonth', () {
    test('returns last calendar day when it falls on a weekday', () {
      // 2025-07-31 is Thursday
      expect(
        BusinessDayHelper.lastBusinessDayOfMonth(2025, 7),
        DateTime(2025, 7, 31),
      );
      // 2025-06-30 is Monday
      expect(
        BusinessDayHelper.lastBusinessDayOfMonth(2025, 6),
        DateTime(2025, 6, 30),
      );
    });

    test('steps back to Friday when month ends on Saturday or Sunday', () {
      // 2025-05-31 is Saturday -> Friday 2025-05-30
      expect(
        BusinessDayHelper.lastBusinessDayOfMonth(2025, 5),
        DateTime(2025, 5, 30),
      );
      // 2025-08-31 is Sunday -> Friday 2025-08-29
      expect(
        BusinessDayHelper.lastBusinessDayOfMonth(2025, 8),
        DateTime(2025, 8, 29),
      );
    });

    test('handles leap year Feb 29 and non-leap Feb 28', () {
      // 2024-02-29 is Thursday
      expect(
        BusinessDayHelper.lastBusinessDayOfMonth(2024, 2),
        DateTime(2024, 2, 29),
      );
      // 2025-02-28 is Friday
      expect(
        BusinessDayHelper.lastBusinessDayOfMonth(2025, 2),
        DateTime(2025, 2, 28),
      );
    });
  });

  group('BusinessDayHelper.subtractBusinessDays', () {
    test('skips Saturday and Sunday when subtracting business days', () {
      // 2025-06-02 is Monday -> -1 = Fri May 30, -2 = Thu May 29
      expect(
        BusinessDayHelper.subtractBusinessDays(DateTime(2025, 6, 2), 2),
        DateTime(2025, 5, 29),
      );
      // 0 business days returns same date
      expect(
        BusinessDayHelper.subtractBusinessDays(DateTime(2025, 6, 2), 0),
        DateTime(2025, 6, 2),
      );
    });
  });

  group('BusinessDayHelper.monthlyReminderTrigger', () {
    test('returns D-2 at default 08:00 and supports custom hour', () {
      // May 2025: last BD is Fri May 30 -> D-2 is Wed May 28
      expect(
        BusinessDayHelper.monthlyReminderTrigger(2025, 5),
        DateTime(2025, 5, 28, 8),
      );
      expect(
        BusinessDayHelper.monthlyReminderTrigger(2025, 5, 20),
        DateTime(2025, 5, 28, 20),
      );
    });

    test('handles D-2 crossing a weekend', () {
      // June 2025: last BD is Mon June 30 -> -1 = Fri 27, -2 = Thu June 26
      expect(
        BusinessDayHelper.monthlyReminderTrigger(2025, 6, 13),
        DateTime(2025, 6, 26, 13),
      );
    });
  });

  group('BusinessDayHelper.firstBusinessDayOfMonth', () {
    test('returns day 1 when month starts on a weekday', () {
      // 2026-12-01 is Tuesday
      expect(
        BusinessDayHelper.firstBusinessDayOfMonth(2026, 12),
        DateTime(2026, 12, 1, 8),
      );
      expect(
        BusinessDayHelper.firstBusinessDayOfMonth(2026, 12, 20),
        DateTime(2026, 12, 1, 20),
      );
    });

    test('advances to Monday when month starts on Saturday or Sunday', () {
      // 2026-08-01 is Saturday -> Monday 2026-08-03
      expect(
        BusinessDayHelper.firstBusinessDayOfMonth(2026, 8),
        DateTime(2026, 8, 3, 8),
      );
      // 2026-11-01 is Sunday -> Monday 2026-11-02
      expect(
        BusinessDayHelper.firstBusinessDayOfMonth(2026, 11, 13),
        DateTime(2026, 11, 2, 13),
      );
    });
  });
}
