import 'package:deduzai/features/accountant_sync/data/accountant_auth_service.dart';
import 'package:deduzai/features/accountant_sync/data/accountant_cloud_gateways.dart';
import 'package:deduzai/features/accountant_sync/domain/accountant_sync_exceptions.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockAccountantAuthGateway extends Mock
    implements AccountantAuthGateway {}

void main() {
  late _MockAccountantAuthGateway authGateway;
  late AccountantAuthService service;

  const user = AuthenticatedCloudUser(
    uid: 'uid-123',
    email: 'maria@example.com',
    displayName: 'Maria',
  );

  setUp(() {
    authGateway = _MockAccountantAuthGateway();
    service = AccountantAuthService(authGateway: authGateway);
  });

  group('AccountantAuthService', () {
    test('does not trigger sign-in methods on construction or currentUser', () {
      when(() => authGateway.currentUser).thenReturn(null);

      expect(service.currentUser, isNull);
      expect(service.isSignedIn, isFalse);

      verify(() => authGateway.currentUser).called(2);
      verifyNoMoreInteractions(authGateway);
    });

    test('exposes currentUser and isSignedIn when authenticated', () {
      when(() => authGateway.currentUser).thenReturn(user);

      expect(service.currentUser, same(user));
      expect(service.isSignedIn, isTrue);
    });

    test('signInWithGoogle delegates and returns authenticated user', () async {
      when(() => authGateway.signInWithGoogle()).thenAnswer((_) async => user);

      final result = await service.signInWithGoogle();

      expect(result, same(user));
      verify(() => authGateway.signInWithGoogle()).called(1);
    });

    test('signInWithGoogle propagates cancellation and failures', () async {
      when(
        () => authGateway.signInWithGoogle(),
      ).thenThrow(const AuthCancelledException());

      await expectLater(
        service.signInWithGoogle,
        throwsA(isA<AuthCancelledException>()),
      );
    });

    test('signInWithApple delegates and returns authenticated user', () async {
      when(() => authGateway.signInWithApple()).thenAnswer((_) async => user);

      final result = await service.signInWithApple();

      expect(result, same(user));
      verify(() => authGateway.signInWithApple()).called(1);
    });

    test(
      'signInWithEmail trims email and delegates when account exists',
      () async {
        when(
          () => authGateway.signInWithEmail(
            email: 'maria@example.com',
            password: 'secret',
          ),
        ).thenAnswer((_) async => user);

        final result = await service.signInWithEmail(
          email: '  maria@example.com ',
          password: 'secret',
        );

        expect(result, same(user));
        verify(
          () => authGateway.signInWithEmail(
            email: 'maria@example.com',
            password: 'secret',
          ),
        ).called(1);
      },
    );

    test(
      'signInWithEmail rejects blank email or empty password without '
      'calling gateway',
      () async {
        await expectLater(
          () => service.signInWithEmail(email: '   ', password: 'secret'),
          throwsA(
            isA<AuthFailedException>().having(
              (e) => e.code,
              'code',
              'invalid-email',
            ),
          ),
        );

        await expectLater(
          () => service.signInWithEmail(
            email: 'maria@example.com',
            password: '',
          ),
          throwsA(
            isA<AuthFailedException>().having(
              (e) => e.code,
              'code',
              'missing-password',
            ),
          ),
        );

        verifyZeroInteractions(authGateway);
      },
    );

    test(
      'signInWithEmail with createIfMissing=true creates account on '
      'user-not-found',
      () async {
        when(
          () => authGateway.signInWithEmail(
            email: 'novo@example.com',
            password: 'password123',
          ),
        ).thenThrow(
          const AuthFailedException(
            code: 'user-not-found',
            userMessage: 'Nenhuma conta encontrada para este e-mail.',
          ),
        );
        when(
          () => authGateway.createAccountWithEmail(
            email: 'novo@example.com',
            password: 'password123',
          ),
        ).thenAnswer((_) async => user);

        final result = await service.signInWithEmail(
          email: ' novo@example.com ',
          password: 'password123',
          createIfMissing: true,
        );

        expect(result, same(user));
        verify(
          () => authGateway.signInWithEmail(
            email: 'novo@example.com',
            password: 'password123',
          ),
        ).called(1);
        verify(
          () => authGateway.createAccountWithEmail(
            email: 'novo@example.com',
            password: 'password123',
          ),
        ).called(1);
      },
    );

    test(
      'signInWithEmail with createIfMissing=true rethrows wrong-password '
      'without creating account',
      () async {
        when(
          () => authGateway.signInWithEmail(
            email: 'maria@example.com',
            password: 'wrong',
          ),
        ).thenThrow(
          const AuthFailedException(
            code: 'wrong-password',
            userMessage: 'E-mail ou senha incorretos.',
          ),
        );

        await expectLater(
          () => service.signInWithEmail(
            email: 'maria@example.com',
            password: 'wrong',
            createIfMissing: true,
          ),
          throwsA(
            isA<AuthFailedException>().having(
              (e) => e.code,
              'code',
              'wrong-password',
            ),
          ),
        );

        verifyNever(
          () => authGateway.createAccountWithEmail(
            email: any(named: 'email'),
            password: any(named: 'password'),
          ),
        );
      },
    );

    test(
      'signInWithEmail with createIfMissing=false rethrows user-not-found',
      () async {
        when(
          () => authGateway.signInWithEmail(
            email: 'missing@example.com',
            password: 'secret',
          ),
        ).thenThrow(
          const AuthFailedException(
            code: 'user-not-found',
            userMessage: 'Nenhuma conta encontrada para este e-mail.',
          ),
        );

        await expectLater(
          () => service.signInWithEmail(
            email: 'missing@example.com',
            password: 'secret',
          ),
          throwsA(
            isA<AuthFailedException>().having(
              (e) => e.code,
              'code',
              'user-not-found',
            ),
          ),
        );

        verifyNever(
          () => authGateway.createAccountWithEmail(
            email: any(named: 'email'),
            password: any(named: 'password'),
          ),
        );
      },
    );

    test('createAccountWithEmail trims email and delegates', () async {
      when(
        () => authGateway.createAccountWithEmail(
          email: 'maria@example.com',
          password: 'secret',
        ),
      ).thenAnswer((_) async => user);

      final result = await service.createAccountWithEmail(
        email: ' maria@example.com ',
        password: 'secret',
      );

      expect(result, same(user));
      verify(
        () => authGateway.createAccountWithEmail(
          email: 'maria@example.com',
          password: 'secret',
        ),
      ).called(1);
    });

    test('reauthentication methods delegate to gateway', () async {
      when(
        () => authGateway.reauthenticateWithGoogle(),
      ).thenAnswer((_) async {});
      when(
        () => authGateway.reauthenticateWithApple(),
      ).thenAnswer((_) async {});
      when(
        () => authGateway.reauthenticateWithEmail(
          email: 'maria@example.com',
          password: 'secret',
        ),
      ).thenAnswer((_) async {});

      await service.reauthenticateWithGoogle();
      await service.reauthenticateWithApple();
      await service.reauthenticateWithEmail(
        email: '  maria@example.com ',
        password: 'secret',
      );

      verify(() => authGateway.reauthenticateWithGoogle()).called(1);
      verify(() => authGateway.reauthenticateWithApple()).called(1);
      verify(
        () => authGateway.reauthenticateWithEmail(
          email: 'maria@example.com',
          password: 'secret',
        ),
      ).called(1);
    });

    test('signOut delegates to gateway', () async {
      when(() => authGateway.signOut()).thenAnswer((_) async {});

      await service.signOut();

      verify(() => authGateway.signOut()).called(1);
    });
  });
}
