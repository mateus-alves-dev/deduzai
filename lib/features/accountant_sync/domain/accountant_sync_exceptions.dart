/// Base exception for accountant linking, authentication, and hybrid sync.
sealed class AccountantSyncException implements Exception {
  const AccountantSyncException(this.userMessage);

  final String userMessage;

  @override
  String toString() => 'AccountantSyncException: $userMessage';
}

/// Thrown when the taxpayer cancels a Google, Apple, or Email sign-in flow.
final class AuthCancelledException extends AccountantSyncException {
  const AuthCancelledException()
    : super('Autenticação cancelada pelo usuário.');
}

/// Thrown when Firebase Auth requires recent sign-in before sensitive actions
/// such as deleting the cloud account.
final class RequiresRecentLoginException extends AccountantSyncException {
  const RequiresRecentLoginException()
    : super(
        'Por segurança, confirme sua identidade entrando novamente antes de '
        'excluir a conta na nuvem.',
      );
}

/// Thrown when cloud authentication fails for reasons other than cancellation.
final class AuthFailedException extends AccountantSyncException {
  const AuthFailedException({
    required String userMessage,
    this.code,
  }) : super(userMessage);

  final String? code;
}

/// Machine-readable cause for an accountant linking failure.
enum AccountantLinkErrorReason {
  notFound,
  inactivePlan,
  capacityReached,
  unauthenticated,
  network,
  unknown,
}

/// Thrown when validating, linking, or unlinking an accountant fails.
final class AccountantLinkException extends AccountantSyncException {
  const AccountantLinkException({
    required this.reason,
    required String userMessage,
  }) : super(userMessage);

  final AccountantLinkErrorReason reason;
}

/// Thrown by sync operations when the cloud session token expired or was
/// revoked so pending outbox items remain queued and Settings prompts re-auth.
final class SyncAuthExpiredException extends AccountantSyncException {
  const SyncAuthExpiredException()
    : super(
        'Sua sessão na nuvem expirou. Entre novamente para retomar a '
        'sincronização.',
      );
}

/// Thrown when a local receipt exceeds Cloud Storage size or MIME limits.
final class OversizedReceiptException extends AccountantSyncException {
  const OversizedReceiptException({
    required this.sizeBytes,
    required this.limitBytes,
    required this.mimeType,
  }) : super(
         'Arquivo excede o limite de envio na nuvem (10 MB para imagens, '
         '20 MB para PDFs).',
       );

  final int sizeBytes;
  final int limitBytes;
  final String mimeType;
}
