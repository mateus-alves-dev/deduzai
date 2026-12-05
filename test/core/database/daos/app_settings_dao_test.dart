import 'package:deduzai/core/database/app_database.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  group('AppSettingsDao', () {
    test('getValue returns null for missing key and stored value after set',
        () async {
      expect(await db.appSettingsDao.getValue('theme_mode'), isNull);

      await db.appSettingsDao.setValue('theme_mode', 'dark');
      expect(await db.appSettingsDao.getValue('theme_mode'), 'dark');
    });

    test('setValue overwrites existing key on conflict', () async {
      await db.appSettingsDao.setValue('reminder_frequency', 'monthly');
      await db.appSettingsDao.setValue('reminder_frequency', 'weekly');

      expect(await db.appSettingsDao.getValue('reminder_frequency'), 'weekly');
    });
  });
}
