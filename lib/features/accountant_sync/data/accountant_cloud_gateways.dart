import 'package:deduzai/features/accountant_sync/domain/models/cloud_fiscal_year_config.dart';
import 'package:deduzai/features/accountant_sync/domain/models/expense_review.dart';

/// Authenticated cloud user snapshot decoupled from Firebase SDK types.
class AuthenticatedCloudUser {
  const AuthenticatedCloudUser({
    required this.uid,
    this.email,
    this.displayName,
  });

  final String uid;
  final String? email;
  final String? displayName;
}

/// Accountant metadata returned by `validateInviteCode`.
class ValidatedAccountantResult {
  const ValidatedAccountantResult({
    required this.accountantId,
    required this.displayName,
    required this.crc,
  });

  final String accountantId;
  final String displayName;
  final String crc;
}

/// Persisted link response returned by `linkAccountant`.
class LinkAccountantResult {
  const LinkAccountantResult({
    required this.activeAccountantId,
    required this.displayName,
    required this.crc,
    required this.consentVersion,
    required this.linkedAt,
    required this.consentAcceptedAt,
  });

  final String activeAccountantId;
  final String displayName;
  final String crc;
  final String consentVersion;
  final DateTime linkedAt;
  final DateTime consentAcceptedAt;
}

/// Gateway for on-demand user authentication (Google, Apple, Email).
abstract interface class AccountantAuthGateway {
  AuthenticatedCloudUser? get currentUser;

  Future<AuthenticatedCloudUser> signInWithGoogle();

  Future<AuthenticatedCloudUser> signInWithApple();

  Future<AuthenticatedCloudUser> signInWithEmail({
    required String email,
    required String password,
  });

  Future<AuthenticatedCloudUser> createAccountWithEmail({
    required String email,
    required String password,
  });

  Future<void> reauthenticateWithGoogle();

  Future<void> reauthenticateWithApple();

  Future<void> reauthenticateWithEmail({
    required String email,
    required String password,
  });

  Future<void> signOut();
}

/// Gateway for `southamerica-east1` callable Cloud Functions.
abstract interface class AccountantFunctionsGateway {
  Future<ValidatedAccountantResult> validateInviteCode(String code);

  Future<LinkAccountantResult> linkAccountant({
    required String code,
    required String consentVersion,
  });

  Future<void> unlinkAccountant();

  Future<void> deleteClientAccount();
}

/// Gateway for pushing outbox mutations and reading shared fiscal-year config.
abstract interface class SyncCloudGateway {
  Future<void> upsertExpense({
    required String clientUid,
    required String expenseId,
    required Map<String, dynamic> data,
  });

  Future<void> upsertReceipt({
    required String clientUid,
    required String receiptId,
    required Map<String, dynamic> data,
  });

  Future<void> uploadReceiptFile({
    required String clientUid,
    required String storagePath,
    required String localPath,
    required String mimeType,
  });

  Future<void> upsertDependent({
    required String clientUid,
    required String dependentId,
    required Map<String, dynamic> data,
  });

  Future<void> upsertMonthlyCheckin({
    required String clientUid,
    required String yearMonth,
    required Map<String, dynamic> data,
  });

  Future<void> deleteMonthlyCheckin({
    required String clientUid,
    required String yearMonth,
  });

  Future<void> upsertTaxProfile({
    required String clientUid,
    required Map<String, int> grossIncomeByYear,
  });

  Future<CloudFiscalYearConfig?> fetchFiscalYearConfig(int year);
}

/// Gateway for reading accountant-authored `reviews` under `users/{uid}`.
abstract interface class ReviewCloudGateway {
  Stream<List<ExpenseReview>> watchReviews(String clientUid);

  Future<List<ExpenseReview>> fetchReviews(String clientUid);
}
