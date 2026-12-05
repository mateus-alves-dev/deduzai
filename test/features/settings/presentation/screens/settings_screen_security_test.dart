import 'package:deduzai/core/database/daos/app_settings_dao.dart';
import 'package:deduzai/core/database/providers/database_providers.dart';
import 'package:deduzai/core/database/tables/app_settings_table.dart';
import 'package:deduzai/features/auth/data/biometric_auth_service.dart';
import 'package:deduzai/features/auth/presentation/providers/app_lock_controller.dart';
import 'package:deduzai/features/notifications/presentation/providers/notification_providers.dart';
import 'package:deduzai/features/settings/presentation/providers/app_info_providers.dart';
import 'package:deduzai/features/settings/presentation/providers/theme_mode_provider.dart';
import 'package:deduzai/features/settings/presentation/screens/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockBiometricAuthService extends Mock implements BiometricAuthService {}

class _MockAppSettingsDao extends Mock implements AppSettingsDao {}

void main() {
  late _MockBiometricAuthService authService;
  late _MockAppSettingsDao settingsDao;

  setUp(() {
    authService = _MockBiometricAuthService();
    settingsDao = _MockAppSettingsDao();
    when(() => settingsDao.setValue(any(), any())).thenAnswer((_) async {});
  });

  Widget buildSettings({
    InitialAppLockConfig initialConfig = const InitialAppLockConfig(),
  }) {
    return ProviderScope(
      overrides: [
        biometricAuthServiceProvider.overrideWithValue(authService),
        appSettingsDaoProvider.overrideWithValue(settingsDao),
        initialAppLockConfigProvider.overrideWithValue(initialConfig),
        reminderFrequencyProvider.overrideWith(
          (ref) async => ReminderFrequency.monthly,
        ),
        reminderTimeOfDayProvider.overrideWith(
          (ref) async => ReminderTimeOfDay.morning,
        ),
        themeModeProvider.overrideWith((ref) async => ThemeMode.system),
        appVersionProvider.overrideWith((ref) async => '0.1.0'),
      ],
      child: const MaterialApp(home: SettingsScreen()),
    );
  }

  Future<void> scrollToSecurity(WidgetTester tester) async {
    await tester.scrollUntilVisible(
      find.text('Segurança'),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'enables app lock after auth, reveals grace period selector, and '
    'persists selected grace period',
    (tester) async {
      when(() => authService.isDeviceSupported()).thenAnswer((_) async => true);
      when(
        () => authService.authenticate(
          localizedReason: any(named: 'localizedReason'),
        ),
      ).thenAnswer((_) async => BiometricAuthResult.success);

      await tester.pumpWidget(buildSettings());
      await tester.pumpAndSettle();
      await scrollToSecurity(tester);

      expect(find.text('Segurança'), findsOneWidget);
      expect(find.text('Tempo para bloquear'), findsNothing);

      await tester.tap(find.byType(SwitchListTile));
      await tester.pumpAndSettle();

      expect(
        tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
        isTrue,
      );
      expect(find.text('Tempo para bloquear'), findsOneWidget);
      expect(find.text('Imediato'), findsOneWidget);
      expect(find.text('1 min'), findsOneWidget);
      expect(find.text('5 min'), findsOneWidget);

      await tester.tap(find.text('5 min'));
      await tester.pumpAndSettle();

      verify(
        () => settingsDao.setValue(
          AppSettingsKeys.biometricLockEnabled,
          'true',
        ),
      ).called(1);
      verify(
        () => settingsDao.setValue(
          AppSettingsKeys.biometricGracePeriod,
          'fiveMinutes',
        ),
      ).called(1);
    },
  );

  testWidgets(
    'keeps switch off when authentication is cancelled while enabling',
    (tester) async {
      when(() => authService.isDeviceSupported()).thenAnswer((_) async => true);
      when(
        () => authService.authenticate(
          localizedReason: any(named: 'localizedReason'),
        ),
      ).thenAnswer((_) async => BiometricAuthResult.cancelled);

      await tester.pumpWidget(buildSettings());
      await tester.pumpAndSettle();
      await scrollToSecurity(tester);

      await tester.tap(find.byType(SwitchListTile));
      await tester.pumpAndSettle();

      expect(
        tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
        isFalse,
      );
      expect(find.text('Tempo para bloquear'), findsNothing);
      verifyNever(() => settingsDao.setValue(any(), any()));
    },
  );

  testWidgets(
    'shows Portuguese SnackBar and keeps switch off on unsupported device',
    (tester) async {
      when(
        () => authService.isDeviceSupported(),
      ).thenAnswer((_) async => false);

      await tester.pumpWidget(buildSettings());
      await tester.pumpAndSettle();
      await scrollToSecurity(tester);

      await tester.tap(find.byType(SwitchListTile));
      await tester.pumpAndSettle();

      expect(
        tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
        isFalse,
      );
      expect(
        find.text(
          'Configure biometria ou senha nas configurações do dispositivo '
          'para ativar o bloqueio.',
        ),
        findsOneWidget,
      );
      verifyNever(() => settingsDao.setValue(any(), any()));
    },
  );

  testWidgets(
    'requires authentication to disable and hides grace period once disabled',
    (tester) async {
      when(() => authService.isDeviceSupported()).thenAnswer((_) async => true);
      var calls = 0;
      when(
        () => authService.authenticate(
          localizedReason: any(named: 'localizedReason'),
        ),
      ).thenAnswer((_) async {
        calls++;
        return calls == 1
            ? BiometricAuthResult.cancelled
            : BiometricAuthResult.success;
      });

      await tester.pumpWidget(
        buildSettings(
          initialConfig: const InitialAppLockConfig(
            enabled: true,
            gracePeriod: BiometricGracePeriod.oneMinute,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await scrollToSecurity(tester);

      expect(
        tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
        isTrue,
      );
      expect(find.text('Tempo para bloquear'), findsOneWidget);

      // First tap cancelled -> remains enabled.
      await tester.tap(find.byType(SwitchListTile));
      await tester.pumpAndSettle();
      expect(
        tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
        isTrue,
      );

      // Second tap succeeds -> disables and hides grace period.
      await tester.tap(find.byType(SwitchListTile));
      await tester.pumpAndSettle();
      expect(
        tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
        isFalse,
      );
      expect(find.text('Tempo para bloquear'), findsNothing);
      verify(
        () => settingsDao.setValue(
          AppSettingsKeys.biometricLockEnabled,
          'false',
        ),
      ).called(1);
    },
  );
}
