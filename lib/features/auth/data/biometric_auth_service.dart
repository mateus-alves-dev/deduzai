import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'biometric_auth_service.g.dart';

/// Result of a local biometric or device-credential authentication attempt.
enum BiometricAuthResult {
  success,
  cancelled,
  notAvailable,
  lockedOut,
  permanentlyLockedOut,
  error,
}

/// Thin testable wrapper around [LocalAuthentication] supporting biometric and
/// device-credential (PIN, passcode, pattern) authentication.
class BiometricAuthService {
  BiometricAuthService({LocalAuthentication? localAuth})
    : _localAuth = localAuth ?? LocalAuthentication();

  final LocalAuthentication _localAuth;

  /// Default prompt message shown by the OS authentication dialog.
  static const defaultReason =
      'Autentique-se para acessar seus dados do DeduzAí.';

  /// Returns `true` when the device supports biometrics or device credentials
  /// (PIN, passcode, or pattern).
  Future<bool> isDeviceSupported() async {
    try {
      return await _localAuth.isDeviceSupported();
    } on LocalAuthException {
      return false;
    } on PlatformException {
      return false;
    } on Exception {
      return false;
    }
  }

  /// Returns the currently enrolled biometric types on this device.
  Future<List<BiometricType>> getAvailableBiometrics() async {
    try {
      return await _localAuth.getAvailableBiometrics();
    } on LocalAuthException {
      return const [];
    } on PlatformException {
      return const [];
    } on Exception {
      return const [];
    }
  }

  /// Prompts the user for local authentication, permitting OS fallback to
  /// device credentials (`biometricOnly: false`) and persisting across
  /// Android/iOS activity backgrounding (`persistAcrossBackgrounding: true` /
  /// `stickyAuth: true`).
  Future<BiometricAuthResult> authenticate({
    String localizedReason = defaultReason,
  }) async {
    try {
      final authenticated = await _localAuth.authenticate(
        localizedReason: localizedReason,
        persistAcrossBackgrounding: true,
      );
      return authenticated
          ? BiometricAuthResult.success
          : BiometricAuthResult.cancelled;
    } on LocalAuthException catch (e) {
      return _mapLocalAuthException(e.code);
    } on PlatformException catch (e) {
      return _mapPlatformException(e.code);
    } on Exception {
      return BiometricAuthResult.error;
    }
  }

  BiometricAuthResult _mapLocalAuthException(
    LocalAuthExceptionCode code,
  ) => switch (code) {
    LocalAuthExceptionCode.userCanceled ||
    LocalAuthExceptionCode.systemCanceled ||
    LocalAuthExceptionCode.timeout => BiometricAuthResult.cancelled,
    LocalAuthExceptionCode.noCredentialsSet => BiometricAuthResult.notAvailable,
    LocalAuthExceptionCode.temporaryLockout => BiometricAuthResult.lockedOut,
    LocalAuthExceptionCode.biometricLockout =>
      BiometricAuthResult.permanentlyLockedOut,
    LocalAuthExceptionCode.authInProgress ||
    LocalAuthExceptionCode.noBiometricsEnrolled ||
    LocalAuthExceptionCode.noBiometricHardware ||
    LocalAuthExceptionCode.biometricHardwareTemporarilyUnavailable ||
    LocalAuthExceptionCode.uiUnavailable ||
    LocalAuthExceptionCode.userRequestedFallback ||
    LocalAuthExceptionCode.deviceError ||
    LocalAuthExceptionCode.unknownError => BiometricAuthResult.error,
  };

  BiometricAuthResult _mapPlatformException(String code) => switch (code) {
    'UserCanceled' ||
    'SystemCanceled' ||
    'Timeout' => BiometricAuthResult.cancelled,
    'PasscodeNotSet' => BiometricAuthResult.notAvailable,
    'LockedOut' => BiometricAuthResult.lockedOut,
    'PermanentlyLockedOut' => BiometricAuthResult.permanentlyLockedOut,
    _ => BiometricAuthResult.error,
  };
}

@Riverpod(keepAlive: true)
BiometricAuthService biometricAuthService(Ref ref) => BiometricAuthService();
