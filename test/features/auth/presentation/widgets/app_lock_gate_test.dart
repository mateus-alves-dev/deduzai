import 'dart:async';

import 'package:deduzai/core/database/daos/app_settings_dao.dart';
import 'package:deduzai/core/database/providers/database_providers.dart';
import 'package:deduzai/core/database/tables/app_settings_table.dart';
import 'package:deduzai/features/auth/data/biometric_auth_service.dart';
import 'package:deduzai/features/auth/presentation/providers/app_lock_controller.dart';
import 'package:deduzai/features/auth/presentation/screens/app_lock_screen.dart';
import 'package:deduzai/features/auth/presentation/widgets/app_lock_gate.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockBiometricAuthService extends Mock implements BiometricAuthService {}

class _MockAppSettingsDao extends Mock implements AppSettingsDao {}

void main() {
  late _MockBiometricAuthService authService;
  late _MockAppSettingsDao settingsDao;
  late DateTime now;

  setUp(() {
    authService = _MockBiometricAuthService();
    settingsDao = _MockAppSettingsDao();
    now = DateTime(2026, 6, 15, 10);

    when(() => settingsDao.setValue(any(), any())).thenAnswer((_) async {});
  });

  Widget buildApp({
    InitialAppLockConfig initialConfig = const InitialAppLockConfig(),
    Widget child = const Scaffold(
      body: Center(child: Text('Conteúdo privado')),
    ),
  }) {
    return ProviderScope(
      overrides: [
        biometricAuthServiceProvider.overrideWithValue(authService),
        appSettingsDaoProvider.overrideWithValue(settingsDao),
        initialAppLockConfigProvider.overrideWithValue(initialConfig),
        appLockClockProvider.overrideWithValue(() => now),
      ],
      child: MaterialApp(
        builder: (context, inner) => AppLockGate(child: inner!),
        home: child,
      ),
    );
  }

  testWidgets(
    'shows child directly without overlay when lock is disabled, including '
    'on inactive/paused lifecycle transitions',
    (tester) async {
      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      expect(find.text('Conteúdo privado'), findsOneWidget);
      expect(find.byType(AppLockScreen), findsNothing);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      expect(find.byType(AppLockScreen), findsNothing);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      expect(find.byType(AppLockScreen), findsNothing);
    },
  );

  testWidgets(
    'auto-triggers authentication on cold launch when locked and reveals '
    'content upon success',
    (tester) async {
      final completer = Completer<BiometricAuthResult>();
      when(() => authService.isDeviceSupported()).thenAnswer((_) async => true);
      when(
        () => authService.authenticate(
          localizedReason: any(named: 'localizedReason'),
        ),
      ).thenAnswer((_) => completer.future);

      await tester.pumpWidget(
        buildApp(
          initialConfig: const InitialAppLockConfig(enabled: true),
        ),
      );
      // Lock screen renders on first frame before auth completes.
      expect(find.byKey(const Key('app_lock_screen')), findsOneWidget);
      expect(find.text('Aplicativo bloqueado'), findsOneWidget);

      await tester.pump();
      verify(
        () => authService.authenticate(
          localizedReason: any(named: 'localizedReason'),
        ),
      ).called(1);

      completer.complete(BiometricAuthResult.success);
      await tester.pumpAndSettle();

      expect(find.byType(AppLockScreen), findsNothing);
      expect(find.text('Conteúdo privado'), findsOneWidget);
    },
  );

  testWidgets(
    'keeps lock screen with Desbloquear retry button after cancellation',
    (tester) async {
      var calls = 0;
      when(() => authService.isDeviceSupported()).thenAnswer((_) async => true);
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
        buildApp(
          initialConfig: const InitialAppLockConfig(enabled: true),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('app_lock_screen')), findsOneWidget);
      expect(find.text('Desbloquear'), findsOneWidget);

      await tester.tap(find.text('Desbloquear'));
      await tester.pumpAndSettle();

      expect(calls, 2);
      expect(find.byType(AppLockScreen), findsNothing);
    },
  );

  testWidgets(
    'displays Portuguese lockout message on temporary and permanent lockout',
    (tester) async {
      when(() => authService.isDeviceSupported()).thenAnswer((_) async => true);
      when(
        () => authService.authenticate(
          localizedReason: any(named: 'localizedReason'),
        ),
      ).thenAnswer((_) async => BiometricAuthResult.lockedOut);

      await tester.pumpWidget(
        buildApp(
          initialConfig: const InitialAppLockConfig(enabled: true),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('senha do dispositivo'), findsOneWidget);
      expect(find.text('Desbloquear'), findsOneWidget);

      when(
        () => authService.authenticate(
          localizedReason: any(named: 'localizedReason'),
        ),
      ).thenAnswer((_) async => BiometricAuthResult.permanentlyLockedOut);

      await tester.tap(find.text('Desbloquear'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Biometria bloqueada'), findsOneWidget);
      expect(find.textContaining('senha do dispositivo'), findsOneWidget);
    },
  );

  testWidgets(
    'offers Continuar sem bloqueio recovery when device security is removed',
    (tester) async {
      when(
        () => authService.authenticate(),
      ).thenAnswer((_) async => BiometricAuthResult.notAvailable);

      await tester.pumpWidget(
        buildApp(
          initialConfig: const InitialAppLockConfig(enabled: true),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Continuar sem bloqueio'), findsOneWidget);

      await tester.tap(find.text('Continuar sem bloqueio'));
      await tester.pumpAndSettle();

      expect(find.byType(AppLockScreen), findsNothing);
      verify(
        () => settingsDao.setValue(
          AppSettingsKeys.biometricLockEnabled,
          'false',
        ),
      ).called(1);
    },
  );

  testWidgets(
    'displays privacy overlay on inactive and removes it on resume within '
    'grace period',
    (tester) async {
      when(() => authService.isDeviceSupported()).thenAnswer((_) async => true);
      when(
        () => authService.authenticate(
          localizedReason: any(named: 'localizedReason'),
        ),
      ).thenAnswer((_) async => BiometricAuthResult.success);

      await tester.pumpWidget(
        buildApp(
          initialConfig: const InitialAppLockConfig(
            enabled: true,
            gracePeriod: BiometricGracePeriod.fiveMinutes,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(AppLockScreen), findsNothing);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      expect(find.byKey(const Key('app_privacy_overlay')), findsOneWidget);
      expect(find.text('DeduzAí'), findsOneWidget);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      now = now.add(const Duration(minutes: 2));

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(find.byType(AppLockScreen), findsNothing);
    },
  );
}
