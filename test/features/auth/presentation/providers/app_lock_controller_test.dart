import 'dart:async';
import 'dart:ui';

import 'package:deduzai/core/database/daos/app_settings_dao.dart';
import 'package:deduzai/core/database/providers/database_providers.dart';
import 'package:deduzai/core/database/tables/app_settings_table.dart';
import 'package:deduzai/features/auth/data/biometric_auth_service.dart';
import 'package:deduzai/features/auth/presentation/providers/app_lock_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockBiometricAuthService extends Mock implements BiometricAuthService {}

class _MockAppSettingsDao extends Mock implements AppSettingsDao {}

void main() {
  late _MockBiometricAuthService authService;
  late _MockAppSettingsDao settingsDao;
  late DateTime now;

  ProviderContainer createContainer({
    InitialAppLockConfig initialConfig = const InitialAppLockConfig(),
  }) {
    final container = ProviderContainer(
      overrides: [
        biometricAuthServiceProvider.overrideWithValue(authService),
        appSettingsDaoProvider.overrideWithValue(settingsDao),
        initialAppLockConfigProvider.overrideWithValue(initialConfig),
        appLockClockProvider.overrideWithValue(() => now),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  setUp(() {
    authService = _MockBiometricAuthService();
    settingsDao = _MockAppSettingsDao();
    now = DateTime(2026, 6, 15, 10);

    when(() => settingsDao.setValue(any(), any())).thenAnswer((_) async {});
  });

  group('cold-launch initialization', () {
    test('starts unlocked and without privacy overlay when disabled', () {
      final container = createContainer();
      final state = container.read(appLockControllerProvider);

      expect(state.enabled, isFalse);
      expect(state.isLocked, isFalse);
      expect(state.isPrivacyOverlayVisible, isFalse);
      expect(state.gracePeriod, BiometricGracePeriod.immediate);
    });

    test('starts locked with privacy overlay when enabled', () {
      final container = createContainer(
        initialConfig: const InitialAppLockConfig(
          enabled: true,
          gracePeriod: BiometricGracePeriod.fiveMinutes,
        ),
      );
      final state = container.read(appLockControllerProvider);

      expect(state.enabled, isTrue);
      expect(state.isLocked, isTrue);
      expect(state.isPrivacyOverlayVisible, isTrue);
      expect(state.gracePeriod, BiometricGracePeriod.fiveMinutes);
    });

    test('parseBiometricGracePeriod parses known values and defaults', () {
      expect(
        parseBiometricGracePeriod('immediate'),
        BiometricGracePeriod.immediate,
      );
      expect(
        parseBiometricGracePeriod('oneMinute'),
        BiometricGracePeriod.oneMinute,
      );
      expect(
        parseBiometricGracePeriod('fiveMinutes'),
        BiometricGracePeriod.fiveMinutes,
      );
      expect(parseBiometricGracePeriod(null), BiometricGracePeriod.immediate);
      expect(
        parseBiometricGracePeriod('unknown'),
        BiometricGracePeriod.immediate,
      );
    });
  });

  group('enableLock', () {
    test('returns notAvailable without persisting when unsupported', () async {
      when(
        () => authService.isDeviceSupported(),
      ).thenAnswer((_) async => false);

      final container = createContainer();
      final result = await container
          .read(appLockControllerProvider.notifier)
          .enableLock();

      expect(result, BiometricAuthResult.notAvailable);
      expect(container.read(appLockControllerProvider).enabled, isFalse);
      verifyNever(
        () => authService.authenticate(
          localizedReason: any(named: 'localizedReason'),
        ),
      );
      verifyNever(() => settingsDao.setValue(any(), any()));
    });

    test('persists enabled=true when authentication succeeds', () async {
      when(() => authService.isDeviceSupported()).thenAnswer((_) async => true);
      when(
        () => authService.authenticate(
          localizedReason: any(named: 'localizedReason'),
        ),
      ).thenAnswer((_) async => BiometricAuthResult.success);

      final container = createContainer();
      final result = await container
          .read(appLockControllerProvider.notifier)
          .enableLock();

      expect(result, BiometricAuthResult.success);
      final state = container.read(appLockControllerProvider);
      expect(state.enabled, isTrue);
      expect(state.isLocked, isFalse);
      expect(state.isPrivacyOverlayVisible, isFalse);
      verify(
        () => settingsDao.setValue(
          AppSettingsKeys.biometricLockEnabled,
          'true',
        ),
      ).called(1);
    });

    test('keeps disabled when authentication is cancelled', () async {
      when(() => authService.isDeviceSupported()).thenAnswer((_) async => true);
      when(
        () => authService.authenticate(
          localizedReason: any(named: 'localizedReason'),
        ),
      ).thenAnswer((_) async => BiometricAuthResult.cancelled);

      final container = createContainer();
      final result = await container
          .read(appLockControllerProvider.notifier)
          .enableLock();

      expect(result, BiometricAuthResult.cancelled);
      expect(container.read(appLockControllerProvider).enabled, isFalse);
      verifyNever(() => settingsDao.setValue(any(), any()));
    });
  });

  group('disableLock', () {
    test('requires authentication and persists false on success', () async {
      when(() => authService.isDeviceSupported()).thenAnswer((_) async => true);
      when(
        () => authService.authenticate(
          localizedReason: any(named: 'localizedReason'),
        ),
      ).thenAnswer((_) async => BiometricAuthResult.success);

      final container = createContainer(
        initialConfig: const InitialAppLockConfig(enabled: true),
      );
      // Unlock first so we're in normal settings session.
      await container.read(appLockControllerProvider.notifier).authenticate();

      final disabled = await container
          .read(appLockControllerProvider.notifier)
          .disableLock();

      expect(disabled, isTrue);
      final state = container.read(appLockControllerProvider);
      expect(state.enabled, isFalse);
      expect(state.isLocked, isFalse);
      verify(
        () => settingsDao.setValue(
          AppSettingsKeys.biometricLockEnabled,
          'false',
        ),
      ).called(1);
    });

    test('stays enabled when disable authentication is cancelled', () async {
      when(() => authService.isDeviceSupported()).thenAnswer((_) async => true);
      when(
        () => authService.authenticate(
          localizedReason: any(named: 'localizedReason'),
        ),
      ).thenAnswer((_) async => BiometricAuthResult.cancelled);

      final container = createContainer(
        initialConfig: const InitialAppLockConfig(enabled: true),
      );

      final disabled = await container
          .read(appLockControllerProvider.notifier)
          .disableLock();

      expect(disabled, isFalse);
      expect(container.read(appLockControllerProvider).enabled, isTrue);
      verifyNever(() => settingsDao.setValue(any(), any()));
    });

    test(
      'disables without blocking when device security was removed',
      () async {
        when(
          () => authService.authenticate(
            localizedReason: any(named: 'localizedReason'),
          ),
        ).thenAnswer((_) async => BiometricAuthResult.notAvailable);

        final container = createContainer(
          initialConfig: const InitialAppLockConfig(enabled: true),
        );

        final disabled = await container
            .read(appLockControllerProvider.notifier)
            .disableLock();

        expect(disabled, isTrue);
        expect(container.read(appLockControllerProvider).enabled, isFalse);
        verify(
          () => settingsDao.setValue(
            AppSettingsKeys.biometricLockEnabled,
            'false',
          ),
        ).called(1);
      },
    );
  });

  group('setGracePeriod', () {
    test('updates state and persists enum name', () async {
      final container = createContainer(
        initialConfig: const InitialAppLockConfig(enabled: true),
      );

      await container
          .read(appLockControllerProvider.notifier)
          .setGracePeriod(BiometricGracePeriod.fiveMinutes);

      expect(
        container.read(appLockControllerProvider).gracePeriod,
        BiometricGracePeriod.fiveMinutes,
      );
      verify(
        () => settingsDao.setValue(
          AppSettingsKeys.biometricGracePeriod,
          'fiveMinutes',
        ),
      ).called(1);
    });
  });

  group('authenticate & error recovery', () {
    test('unlocks and clears privacy overlay on success', () async {
      when(() => authService.isDeviceSupported()).thenAnswer((_) async => true);
      when(
        () => authService.authenticate(
          localizedReason: any(named: 'localizedReason'),
        ),
      ).thenAnswer((_) async => BiometricAuthResult.success);

      final container = createContainer(
        initialConfig: const InitialAppLockConfig(enabled: true),
      );

      final result = await container
          .read(appLockControllerProvider.notifier)
          .authenticate();

      expect(result, BiometricAuthResult.success);
      final state = container.read(appLockControllerProvider);
      expect(state.isLocked, isFalse);
      expect(state.isPrivacyOverlayVisible, isFalse);
      expect(state.authError, isNull);
    });

    test('stays locked with cancelled error on user cancel', () async {
      when(() => authService.isDeviceSupported()).thenAnswer((_) async => true);
      when(
        () => authService.authenticate(
          localizedReason: any(named: 'localizedReason'),
        ),
      ).thenAnswer((_) async => BiometricAuthResult.cancelled);

      final container = createContainer(
        initialConfig: const InitialAppLockConfig(enabled: true),
      );

      await container.read(appLockControllerProvider.notifier).authenticate();

      final state = container.read(appLockControllerProvider);
      expect(state.isLocked, isTrue);
      expect(state.isPrivacyOverlayVisible, isTrue);
      expect(state.authError, AppLockError.cancelled);
    });

    test('stays locked with lockedOut error on temporary lockout', () async {
      when(() => authService.isDeviceSupported()).thenAnswer((_) async => true);
      when(
        () => authService.authenticate(
          localizedReason: any(named: 'localizedReason'),
        ),
      ).thenAnswer((_) async => BiometricAuthResult.lockedOut);

      final container = createContainer(
        initialConfig: const InitialAppLockConfig(enabled: true),
      );

      await container.read(appLockControllerProvider.notifier).authenticate();

      expect(
        container.read(appLockControllerProvider).authError,
        AppLockError.lockedOut,
      );
      expect(container.read(appLockControllerProvider).isLocked, isTrue);
    });

    test(
      'stays locked with permanentlyLockedOut error on permanent lockout',
      () async {
        when(
          () => authService.isDeviceSupported(),
        ).thenAnswer((_) async => true);
        when(
          () => authService.authenticate(
            localizedReason: any(named: 'localizedReason'),
          ),
        ).thenAnswer((_) async => BiometricAuthResult.permanentlyLockedOut);

        final container = createContainer(
          initialConfig: const InitialAppLockConfig(enabled: true),
        );

        await container.read(appLockControllerProvider.notifier).authenticate();

        expect(
          container.read(appLockControllerProvider).authError,
          AppLockError.permanentlyLockedOut,
        );
      },
    );

    test(
      'sets noDeviceSecurity error and recovers cleanly via '
      'recoverFromRemovedDeviceSecurity',
      () async {
        when(
          () => authService.authenticate(),
        ).thenAnswer((_) async => BiometricAuthResult.notAvailable);

        final container = createContainer(
          initialConfig: const InitialAppLockConfig(enabled: true),
        );

        await container.read(appLockControllerProvider.notifier).authenticate();

        expect(
          container.read(appLockControllerProvider).authError,
          AppLockError.noDeviceSecurity,
        );
        expect(container.read(appLockControllerProvider).isLocked, isTrue);

        await container
            .read(appLockControllerProvider.notifier)
            .recoverFromRemovedDeviceSecurity();

        final recovered = container.read(appLockControllerProvider);
        expect(recovered.enabled, isFalse);
        expect(recovered.isLocked, isFalse);
        expect(recovered.isPrivacyOverlayVisible, isFalse);
        expect(recovered.authError, isNull);
        verify(
          () => settingsDao.setValue(
            AppSettingsKeys.biometricLockEnabled,
            'false',
          ),
        ).called(1);
      },
    );

    test(
      'keeps the app locked after an authentication service error',
      () async {
        when(
          () => authService.authenticate(),
        ).thenAnswer((_) async => BiometricAuthResult.error);
        final container = createContainer(
          initialConfig: const InitialAppLockConfig(enabled: true),
        );
        final controller = container.read(appLockControllerProvider.notifier);

        await controller.authenticate();
        await controller.recoverFromRemovedDeviceSecurity();

        final state = container.read(appLockControllerProvider);
        expect(state.authError, AppLockError.unknown);
        expect(state.isLocked, isTrue);
        verifyNever(() => settingsDao.setValue(any(), any()));
      },
    );
  });

  group('handleLifecycleChange', () {
    test('does not show privacy overlay when app lock is disabled', () async {
      final container = createContainer();
      final controller = container.read(appLockControllerProvider.notifier);

      await controller.handleLifecycleChange(AppLifecycleState.inactive);
      expect(
        container.read(appLockControllerProvider).isPrivacyOverlayVisible,
        isFalse,
      );

      await controller.handleLifecycleChange(AppLifecycleState.paused);
      expect(
        container.read(appLockControllerProvider).isPrivacyOverlayVisible,
        isFalse,
      );
    });

    test(
      'shows privacy overlay on inactive and removes it on resume without '
      're-locking when never backgrounded',
      () async {
        when(
          () => authService.isDeviceSupported(),
        ).thenAnswer((_) async => true);
        when(
          () => authService.authenticate(
            localizedReason: any(named: 'localizedReason'),
          ),
        ).thenAnswer((_) async => BiometricAuthResult.success);

        final container = createContainer(
          initialConfig: const InitialAppLockConfig(enabled: true),
        );
        final controller = container.read(appLockControllerProvider.notifier);
        await controller.authenticate();
        clearInteractions(authService);

        await controller.handleLifecycleChange(AppLifecycleState.inactive);
        expect(
          container.read(appLockControllerProvider).isPrivacyOverlayVisible,
          isTrue,
        );
        expect(container.read(appLockControllerProvider).isLocked, isFalse);

        await controller.handleLifecycleChange(AppLifecycleState.resumed);
        expect(
          container.read(appLockControllerProvider).isPrivacyOverlayVisible,
          isFalse,
        );
        expect(container.read(appLockControllerProvider).isLocked, isFalse);
        verifyNever(
          () => authService.authenticate(
            localizedReason: any(named: 'localizedReason'),
          ),
        );
      },
    );

    test(
      're-locks immediately when gracePeriod is immediate on paused->resumed',
      () async {
        when(
          () => authService.isDeviceSupported(),
        ).thenAnswer((_) async => true);
        var authCount = 0;
        when(
          () => authService.authenticate(
            localizedReason: any(named: 'localizedReason'),
          ),
        ).thenAnswer((_) async {
          authCount++;
          // First call unlocks cold launch; second call stays cancelled so we
          // can assert locked state after resume.
          return authCount == 1
              ? BiometricAuthResult.success
              : BiometricAuthResult.cancelled;
        });

        final container = createContainer(
          initialConfig: const InitialAppLockConfig(enabled: true),
        );
        final controller = container.read(appLockControllerProvider.notifier);
        await controller.authenticate();

        await controller.handleLifecycleChange(AppLifecycleState.paused);
        expect(
          container.read(appLockControllerProvider).isPrivacyOverlayVisible,
          isTrue,
        );

        await controller.handleLifecycleChange(AppLifecycleState.resumed);
        expect(authCount, 2);
        expect(container.read(appLockControllerProvider).isLocked, isTrue);
      },
    );

    test(
      'does not re-lock when returning within 5 min grace period (after 2 min)',
      () async {
        when(
          () => authService.isDeviceSupported(),
        ).thenAnswer((_) async => true);
        when(
          () => authService.authenticate(
            localizedReason: any(named: 'localizedReason'),
          ),
        ).thenAnswer((_) async => BiometricAuthResult.success);

        final container = createContainer(
          initialConfig: const InitialAppLockConfig(
            enabled: true,
            gracePeriod: BiometricGracePeriod.fiveMinutes,
          ),
        );
        final controller = container.read(appLockControllerProvider.notifier);
        await controller.authenticate();
        clearInteractions(authService);

        await controller.handleLifecycleChange(AppLifecycleState.paused);
        now = now.add(const Duration(minutes: 2));
        await controller.handleLifecycleChange(AppLifecycleState.resumed);

        final state = container.read(appLockControllerProvider);
        expect(state.isLocked, isFalse);
        expect(state.isPrivacyOverlayVisible, isFalse);
        verifyNever(
          () => authService.authenticate(
            localizedReason: any(named: 'localizedReason'),
          ),
        );
      },
    );

    test(
      're-locks when background duration meets or exceeds 1 min grace period',
      () async {
        when(
          () => authService.isDeviceSupported(),
        ).thenAnswer((_) async => true);
        var calls = 0;
        when(
          () => authService.authenticate(
            localizedReason: any(named: 'localizedReason'),
          ),
        ).thenAnswer((_) async {
          calls++;
          return calls == 1
              ? BiometricAuthResult.success
              : BiometricAuthResult.cancelled;
        });

        final container = createContainer(
          initialConfig: const InitialAppLockConfig(
            enabled: true,
            gracePeriod: BiometricGracePeriod.oneMinute,
          ),
        );
        final controller = container.read(appLockControllerProvider.notifier);
        await controller.authenticate();

        await controller.handleLifecycleChange(AppLifecycleState.hidden);
        now = now.add(const Duration(seconds: 60));
        await controller.handleLifecycleChange(AppLifecycleState.resumed);

        expect(calls, 2);
        expect(container.read(appLockControllerProvider).isLocked, isTrue);
      },
    );

    test(
      'ignores inactive/resumed lifecycle transitions while isAuthenticating '
      'is true to prevent duplicate prompts',
      () async {
        final completer = Completer<BiometricAuthResult>();
        when(
          () => authService.isDeviceSupported(),
        ).thenAnswer((_) async => true);
        when(
          () => authService.authenticate(
            localizedReason: any(named: 'localizedReason'),
          ),
        ).thenAnswer((_) => completer.future);

        final container = createContainer(
          initialConfig: const InitialAppLockConfig(enabled: true),
        );
        final controller = container.read(appLockControllerProvider.notifier);

        final authFuture = controller.authenticate();
        expect(
          container.read(appLockControllerProvider).isAuthenticating,
          isTrue,
        );

        await controller.handleLifecycleChange(AppLifecycleState.inactive);
        await controller.handleLifecycleChange(AppLifecycleState.paused);
        await controller.handleLifecycleChange(AppLifecycleState.resumed);

        completer.complete(BiometricAuthResult.success);
        await authFuture;

        verify(
          () => authService.authenticate(
            localizedReason: any(named: 'localizedReason'),
          ),
        ).called(1);
        expect(container.read(appLockControllerProvider).isLocked, isFalse);
      },
    );

    test(
      'does not auto-retrigger authenticate on resumed after explicit cancel',
      () async {
        when(
          () => authService.isDeviceSupported(),
        ).thenAnswer((_) async => true);
        when(
          () => authService.authenticate(
            localizedReason: any(named: 'localizedReason'),
          ),
        ).thenAnswer((_) async => BiometricAuthResult.cancelled);

        final container = createContainer(
          initialConfig: const InitialAppLockConfig(enabled: true),
        );
        final controller = container.read(appLockControllerProvider.notifier);

        await controller.authenticate();
        expect(
          container.read(appLockControllerProvider).authError,
          AppLockError.cancelled,
        );

        // Delayed resumed event from OS biometric sheet dismissal.
        await controller.handleLifecycleChange(AppLifecycleState.resumed);

        verify(
          () => authService.authenticate(
            localizedReason: any(named: 'localizedReason'),
          ),
        ).called(1);
      },
    );
  });
}
