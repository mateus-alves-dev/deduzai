import 'dart:ui';

import 'package:deduzai/core/database/providers/database_providers.dart';
import 'package:deduzai/core/database/tables/app_settings_table.dart';
import 'package:deduzai/features/auth/data/biometric_auth_service.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'app_lock_controller.freezed.dart';
part 'app_lock_controller.g.dart';

/// Error state surfaced on the lock screen after a failed unlock attempt.
enum AppLockError {
  cancelled,
  lockedOut,
  permanentlyLockedOut,
  noDeviceSecurity,
  unknown,
}

/// Parses a persisted [AppSettingsKeys.biometricGracePeriod] string value,
/// defaulting to [BiometricGracePeriod.immediate] when absent or unrecognized.
BiometricGracePeriod parseBiometricGracePeriod(String? raw) {
  if (raw == null) return BiometricGracePeriod.immediate;
  return BiometricGracePeriod.values.firstWhere(
    (period) => period.name == raw,
    orElse: () => BiometricGracePeriod.immediate,
  );
}

/// Preloaded app-lock configuration injected at bootstrap so cold launch
/// renders the lock gate on the first frame without flashing sensitive screens.
@immutable
class InitialAppLockConfig {
  const InitialAppLockConfig({
    this.enabled = false,
    this.gracePeriod = BiometricGracePeriod.immediate,
  });

  final bool enabled;
  final BiometricGracePeriod gracePeriod;
}

@Riverpod(keepAlive: true)
InitialAppLockConfig initialAppLockConfig(Ref ref) =>
    const InitialAppLockConfig();

@Riverpod(keepAlive: true)
DateTime Function() appLockClock(Ref ref) => DateTime.now;

/// Immutable UI and lifecycle state for the biometric app lock.
@freezed
abstract class AppLockState with _$AppLockState {
  const factory AppLockState({
    required bool enabled,
    required BiometricGracePeriod gracePeriod,
    required bool isLocked,
    required bool isPrivacyOverlayVisible,
    @Default(false) bool isAuthenticating,
    DateTime? lastBackgroundedAt,
    AppLockError? authError,
  }) = _AppLockState;
}

/// Manages biometric/device-credential app lock state, persistence, grace-period
/// re-locking on lifecycle transitions, and lockout/recovery flows.
@Riverpod(keepAlive: true)
class AppLockController extends _$AppLockController {
  bool _isForeground = true;

  @override
  AppLockState build() {
    final config = ref.watch(initialAppLockConfigProvider);
    return AppLockState(
      enabled: config.enabled,
      gracePeriod: config.gracePeriod,
      isLocked: config.enabled,
      isPrivacyOverlayVisible: config.enabled,
    );
  }

  /// Attempts to enable app lock after verifying device support and completing
  /// a local authentication challenge.
  Future<BiometricAuthResult> enableLock() async {
    if (state.isAuthenticating) return BiometricAuthResult.cancelled;

    state = state.copyWith(isAuthenticating: true, authError: null);
    try {
      final authService = ref.read(biometricAuthServiceProvider);
      if (!await authService.isDeviceSupported() || !ref.mounted) {
        return BiometricAuthResult.notAvailable;
      }

      final result = await authService.authenticate(
        localizedReason: 'Autentique-se para ativar o bloqueio do DeduzAí.',
      );
      if (!ref.mounted) return result;

      if (result == BiometricAuthResult.success) {
        final dao = ref.read(appSettingsDaoProvider);
        await dao.setValue(AppSettingsKeys.biometricLockEnabled, 'true');
        if (!ref.mounted) return result;

        state = state.copyWith(
          enabled: true,
          isLocked: false,
          lastBackgroundedAt: null,
        );
      }
      return result;
    } on Object {
      return BiometricAuthResult.error;
    } finally {
      _finishAuthentication();
    }
  }

  /// Attempts to disable app lock after verifying local authentication.
  ///
  /// If device security has been removed externally, disables the lock cleanly
  /// without blocking the user. Returns `true` if lock is now disabled.
  Future<bool> disableLock() async {
    if (!state.enabled) return true;
    if (state.isAuthenticating) return false;

    state = state.copyWith(isAuthenticating: true);
    try {
      final result = await ref
          .read(biometricAuthServiceProvider)
          .authenticate(
            localizedReason:
                'Autentique-se para desativar o bloqueio do DeduzAí.',
          );
      if (!ref.mounted) return false;

      if (result == BiometricAuthResult.success ||
          result == BiometricAuthResult.notAvailable) {
        await _persistDisabled();
        return true;
      }

      return false;
    } on Object {
      return false;
    } finally {
      _finishAuthentication();
    }
  }

  /// Updates and persists the background inactivity grace period.
  Future<void> setGracePeriod(BiometricGracePeriod period) async {
    final dao = ref.read(appSettingsDaoProvider);
    await dao.setValue(AppSettingsKeys.biometricGracePeriod, period.name);
    if (ref.mounted) state = state.copyWith(gracePeriod: period);
  }

  /// Resets in-memory lock state to disabled and unlocked after full local
  /// data erasure.
  void reset() {
    state = const AppLockState(
      enabled: false,
      gracePeriod: BiometricGracePeriod.immediate,
      isLocked: false,
      isPrivacyOverlayVisible: false,
    );
  }

  /// Prompts the user to unlock the application when locked.
  Future<BiometricAuthResult> authenticate() async {
    if (!state.isLocked) return BiometricAuthResult.success;
    if (state.isAuthenticating) return BiometricAuthResult.cancelled;

    state = state.copyWith(isAuthenticating: true, authError: null);
    BiometricAuthResult result;
    try {
      result = await ref.read(biometricAuthServiceProvider).authenticate();
    } on Object {
      result = BiometricAuthResult.error;
    }
    if (!ref.mounted) return result;

    final error = switch (result) {
      BiometricAuthResult.success => null,
      BiometricAuthResult.cancelled => AppLockError.cancelled,
      BiometricAuthResult.notAvailable => AppLockError.noDeviceSecurity,
      BiometricAuthResult.lockedOut => AppLockError.lockedOut,
      BiometricAuthResult.permanentlyLockedOut =>
        AppLockError.permanentlyLockedOut,
      BiometricAuthResult.error => AppLockError.unknown,
    };
    state = state.copyWith(
      isLocked: error != null,
      isPrivacyOverlayVisible: error != null || !_isForeground,
      isAuthenticating: false,
      lastBackgroundedAt: null,
      authError: error,
    );
    return result;
  }

  /// Disables app lock and unlocks access when OS device security has been
  /// removed externally so offline local data remains accessible.
  Future<void> recoverFromRemovedDeviceSecurity() async {
    if (state.authError != AppLockError.noDeviceSecurity ||
        state.isAuthenticating) {
      return;
    }

    state = state.copyWith(isAuthenticating: true);
    try {
      await _persistDisabled();
    } on Exception {
      if (ref.mounted) state = state.copyWith(authError: AppLockError.unknown);
    } finally {
      _finishAuthentication();
    }
  }

  /// Coordinates privacy overlay visibility and grace-period re-locking across
  /// Flutter [AppLifecycleState] transitions.
  Future<void> handleLifecycleChange(AppLifecycleState lifecycleState) async {
    _isForeground = lifecycleState == AppLifecycleState.resumed;
    if (!state.enabled) return;

    final clock = ref.read(appLockClockProvider);

    switch (lifecycleState) {
      case AppLifecycleState.inactive:
        state = state.copyWith(isPrivacyOverlayVisible: true);
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
        state = state.copyWith(
          isPrivacyOverlayVisible: true,
          lastBackgroundedAt: state.isAuthenticating
              ? state.lastBackgroundedAt
              : state.lastBackgroundedAt ?? clock(),
        );
      case AppLifecycleState.detached:
        break;
      case AppLifecycleState.resumed:
        if (state.isAuthenticating) return;
        final backgroundedAt = state.lastBackgroundedAt;
        if (state.isLocked) {
          state = state.copyWith(
            isPrivacyOverlayVisible: true,
            lastBackgroundedAt: null,
          );
          if (state.authError == null) {
            await authenticate();
          }
          return;
        }

        if (backgroundedAt == null) {
          state = state.copyWith(isPrivacyOverlayVisible: false);
          return;
        }

        final elapsed = clock().difference(backgroundedAt);
        final shouldLock =
            state.gracePeriod == BiometricGracePeriod.immediate ||
            elapsed >= state.gracePeriod.duration;

        if (shouldLock) {
          state = state.copyWith(
            isLocked: true,
            isPrivacyOverlayVisible: true,
            lastBackgroundedAt: null,
            authError: null,
          );
          await authenticate();
        } else {
          state = state.copyWith(
            isPrivacyOverlayVisible: false,
            lastBackgroundedAt: null,
          );
        }
    }
  }

  void _finishAuthentication() {
    if (!ref.mounted) return;
    state = state.copyWith(
      isAuthenticating: false,
      isPrivacyOverlayVisible:
          state.enabled && (state.isLocked || !_isForeground),
    );
  }

  Future<void> _persistDisabled() async {
    final dao = ref.read(appSettingsDaoProvider);
    await dao.setValue(AppSettingsKeys.biometricLockEnabled, 'false');
    if (!ref.mounted) return;
    state = state.copyWith(
      enabled: false,
      isLocked: false,
      isPrivacyOverlayVisible: false,
      lastBackgroundedAt: null,
      authError: null,
    );
  }
}
