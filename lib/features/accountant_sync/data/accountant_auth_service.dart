import 'package:deduzai/features/accountant_sync/data/accountant_cloud_gateways.dart';
import 'package:deduzai/features/accountant_sync/domain/accountant_sync_exceptions.dart';

/// On-demand cloud authentication service wrapping [AccountantAuthGateway].
///
/// Never initializes Firebase or triggers network activity until an explicit
/// sign-in, re-authentication, or sign-out method is invoked.
class AccountantAuthService {
  AccountantAuthService({required AccountantAuthGateway authGateway})
    : _authGateway = authGateway;

  final AccountantAuthGateway _authGateway;

  /// Currently authenticated cloud user, or `null` when unauthenticated or
  /// before Firebase has been initialized.
  AuthenticatedCloudUser? get currentUser => _authGateway.currentUser;

  /// Whether a cloud user session is currently active.
  bool get isSignedIn => currentUser != null;

  /// Signs the taxpayer in with Google on demand.
  Future<AuthenticatedCloudUser> signInWithGoogle() =>
      _authGateway.signInWithGoogle();

  /// Signs the taxpayer in with Sign in with Apple on demand.
  Future<AuthenticatedCloudUser> signInWithApple() =>
      _authGateway.signInWithApple();

  /// Signs the taxpayer in with email and password.
  ///
  /// When [createIfMissing] is `true` and the account does not exist yet
  /// (`user-not-found`), creates a new cloud account automatically.
  Future<AuthenticatedCloudUser> signInWithEmail({
    required String email,
    required String password,
    bool createIfMissing = false,
  }) async {
    final normalizedEmail = _validateEmail(email);
    _validatePassword(password);

    try {
      return await _authGateway.signInWithEmail(
        email: normalizedEmail,
        password: password,
      );
    } on AuthFailedException catch (error) {
      if (createIfMissing && error.code == 'user-not-found') {
        return _authGateway.createAccountWithEmail(
          email: normalizedEmail,
          password: password,
        );
      }
      rethrow;
    }
  }

  /// Creates a new cloud account with email and password.
  Future<AuthenticatedCloudUser> createAccountWithEmail({
    required String email,
    required String password,
  }) {
    final normalizedEmail = _validateEmail(email);
    _validatePassword(password);
    return _authGateway.createAccountWithEmail(
      email: normalizedEmail,
      password: password,
    );
  }

  /// Re-authenticates the active session with Google before sensitive actions.
  Future<void> reauthenticateWithGoogle() =>
      _authGateway.reauthenticateWithGoogle();

  /// Re-authenticates the active session with Apple before sensitive actions.
  Future<void> reauthenticateWithApple() =>
      _authGateway.reauthenticateWithApple();

  /// Re-authenticates the active session with email and password before
  /// sensitive actions.
  Future<void> reauthenticateWithEmail({
    required String email,
    required String password,
  }) {
    final normalizedEmail = _validateEmail(email);
    _validatePassword(password);
    return _authGateway.reauthenticateWithEmail(
      email: normalizedEmail,
      password: password,
    );
  }

  /// Signs out of the active cloud session without altering local Drift data.
  Future<void> signOut() => _authGateway.signOut();

  String _validateEmail(String email) {
    final normalized = email.trim();
    if (normalized.isEmpty) {
      throw const AuthFailedException(
        code: 'invalid-email',
        userMessage: 'Informe um e-mail válido.',
      );
    }
    return normalized;
  }

  void _validatePassword(String password) {
    if (password.isEmpty) {
      throw const AuthFailedException(
        code: 'missing-password',
        userMessage: 'Informe sua senha.',
      );
    }
  }
}
