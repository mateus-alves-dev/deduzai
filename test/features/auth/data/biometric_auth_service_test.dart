import 'package:deduzai/features/auth/data/biometric_auth_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_auth/local_auth.dart';
import 'package:mocktail/mocktail.dart';

class _MockLocalAuthentication extends Mock implements LocalAuthentication {}

void main() {
  late _MockLocalAuthentication localAuth;
  late BiometricAuthService service;

  setUp(() {
    localAuth = _MockLocalAuthentication();
    service = BiometricAuthService(localAuth: localAuth);
  });

  group('isDeviceSupported', () {
    test('returns true when LocalAuthentication reports supported', () async {
      when(() => localAuth.isDeviceSupported()).thenAnswer((_) async => true);

      expect(await service.isDeviceSupported(), isTrue);
    });

    test(
      'returns false when LocalAuthentication reports unsupported',
      () async {
        when(
          () => localAuth.isDeviceSupported(),
        ).thenAnswer((_) async => false);

        expect(await service.isDeviceSupported(), isFalse);
      },
    );

    test('returns false when LocalAuthException is thrown', () async {
      when(() => localAuth.isDeviceSupported()).thenThrow(
        const LocalAuthException(code: LocalAuthExceptionCode.deviceError),
      );

      expect(await service.isDeviceSupported(), isFalse);
    });

    test('returns false when PlatformException is thrown', () async {
      when(
        () => localAuth.isDeviceSupported(),
      ).thenThrow(PlatformException(code: 'NotAvailable'));

      expect(await service.isDeviceSupported(), isFalse);
    });
  });

  group('getAvailableBiometrics', () {
    test('returns biometrics reported by LocalAuthentication', () async {
      when(() => localAuth.getAvailableBiometrics()).thenAnswer(
        (_) async => [BiometricType.face, BiometricType.fingerprint],
      );

      expect(
        await service.getAvailableBiometrics(),
        equals([BiometricType.face, BiometricType.fingerprint]),
      );
    });

    test('returns empty list when exception is thrown', () async {
      when(() => localAuth.getAvailableBiometrics()).thenThrow(
        const LocalAuthException(code: LocalAuthExceptionCode.uiUnavailable),
      );

      expect(await service.getAvailableBiometrics(), isEmpty);
    });
  });

  group('authenticate', () {
    test(
      'passes biometricOnly=false and persistAcrossBackgrounding=true '
      'and returns success when authenticated',
      () async {
        when(
          () => localAuth.authenticate(
            localizedReason: any(named: 'localizedReason'),
            persistAcrossBackgrounding: any(
              named: 'persistAcrossBackgrounding',
            ),
            biometricOnly: any(named: 'biometricOnly'),
          ),
        ).thenAnswer((_) async => true);

        final result = await service.authenticate(
          localizedReason: 'Desbloquear DeduzAí',
        );

        expect(result, BiometricAuthResult.success);
        verify(
          () => localAuth.authenticate(
            localizedReason: 'Desbloquear DeduzAí',
            persistAcrossBackgrounding: true,
          ),
        ).called(1);
      },
    );

    test(
      'returns cancelled when LocalAuthentication returns false',
      () async {
        when(
          () => localAuth.authenticate(
            localizedReason: any(named: 'localizedReason'),
            persistAcrossBackgrounding: any(
              named: 'persistAcrossBackgrounding',
            ),
          ),
        ).thenAnswer((_) async => false);

        expect(await service.authenticate(), BiometricAuthResult.cancelled);
      },
    );

    for (final entry in <(LocalAuthExceptionCode, BiometricAuthResult)>[
      (LocalAuthExceptionCode.userCanceled, BiometricAuthResult.cancelled),
      (LocalAuthExceptionCode.systemCanceled, BiometricAuthResult.cancelled),
      (LocalAuthExceptionCode.timeout, BiometricAuthResult.cancelled),
      (
        LocalAuthExceptionCode.noCredentialsSet,
        BiometricAuthResult.notAvailable,
      ),
      (
        LocalAuthExceptionCode.noBiometricsEnrolled,
        BiometricAuthResult.error,
      ),
      (
        LocalAuthExceptionCode.noBiometricHardware,
        BiometricAuthResult.error,
      ),
      (
        LocalAuthExceptionCode.biometricHardwareTemporarilyUnavailable,
        BiometricAuthResult.error,
      ),
      (LocalAuthExceptionCode.temporaryLockout, BiometricAuthResult.lockedOut),
      (
        LocalAuthExceptionCode.biometricLockout,
        BiometricAuthResult.permanentlyLockedOut,
      ),
      (LocalAuthExceptionCode.deviceError, BiometricAuthResult.error),
      (LocalAuthExceptionCode.unknownError, BiometricAuthResult.error),
      (LocalAuthExceptionCode.authInProgress, BiometricAuthResult.error),
    ]) {
      test(
        'maps LocalAuthExceptionCode.${entry.$1.name} to ${entry.$2}',
        () async {
          when(
            () => localAuth.authenticate(
              localizedReason: any(named: 'localizedReason'),
              persistAcrossBackgrounding: any(
                named: 'persistAcrossBackgrounding',
              ),
            ),
          ).thenThrow(LocalAuthException(code: entry.$1));

          expect(await service.authenticate(), entry.$2);
        },
      );
    }

    for (final entry in <(String, BiometricAuthResult)>[
      ('UserCanceled', BiometricAuthResult.cancelled),
      ('SystemCanceled', BiometricAuthResult.cancelled),
      ('NotAvailable', BiometricAuthResult.error),
      ('PasscodeNotSet', BiometricAuthResult.notAvailable),
      ('NotEnrolled', BiometricAuthResult.error),
      ('LockedOut', BiometricAuthResult.lockedOut),
      ('PermanentlyLockedOut', BiometricAuthResult.permanentlyLockedOut),
      ('SomeOtherCode', BiometricAuthResult.error),
    ]) {
      test('maps PlatformException(${entry.$1}) to ${entry.$2}', () async {
        when(
          () => localAuth.authenticate(
            localizedReason: any(named: 'localizedReason'),
            persistAcrossBackgrounding: any(
              named: 'persistAcrossBackgrounding',
            ),
          ),
        ).thenThrow(PlatformException(code: entry.$1));

        expect(await service.authenticate(), entry.$2);
      });
    }
  });
}
