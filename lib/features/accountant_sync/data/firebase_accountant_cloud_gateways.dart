import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:crypto/crypto.dart';
import 'package:deduzai/app/flavors.dart';
import 'package:deduzai/core/domain/models/category.dart';
import 'package:deduzai/features/accountant_sync/data/accountant_cloud_gateways.dart';
import 'package:deduzai/features/accountant_sync/data/lazy_firebase_initializer.dart';
import 'package:deduzai/features/accountant_sync/domain/accountant_sync_exceptions.dart';
import 'package:deduzai/features/accountant_sync/domain/models/cloud_fiscal_year_config.dart';
import 'package:deduzai/features/accountant_sync/domain/models/expense_review.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

/// Firebase-backed [AccountantAuthGateway] initializing Firebase only on call.
class FirebaseAccountantAuthGateway implements AccountantAuthGateway {
  FirebaseAccountantAuthGateway({
    required LazyFirebaseInitializer initializer,
    required AppFlavor flavor,
  }) : _initializer = initializer,
       _flavor = flavor;

  final LazyFirebaseInitializer _initializer;
  final AppFlavor _flavor;
  bool _googleSignInInitialized = false;

  @override
  AuthenticatedCloudUser? get currentUser {
    if (!_initializer.isInitialized) return null;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return null;
    return AuthenticatedCloudUser(
      uid: user.uid,
      email: user.email,
      displayName: user.displayName,
    );
  }

  Future<FirebaseAuth> _auth() async {
    final app = await _initializer.ensureInitialized(_flavor);
    return FirebaseAuth.instanceFor(app: app);
  }

  Future<void> _ensureGoogleSignInInitialized() async {
    if (_googleSignInInitialized) return;
    const serverClientId = String.fromEnvironment('FIREBASE_SERVER_CLIENT_ID');
    await GoogleSignIn.instance.initialize(
      serverClientId: serverClientId.isNotEmpty ? serverClientId : null,
    );
    _googleSignInInitialized = true;
  }

  Future<OAuthCredential> _buildGoogleCredential() async {
    await _ensureGoogleSignInInitialized();
    try {
      final account = await GoogleSignIn.instance.authenticate(
        scopeHint: const ['email', 'profile'],
      );
      final idToken = account.authentication.idToken;
      final authz = await account.authorizationClient.authorizationForScopes(
        const ['email', 'profile'],
      );
      if (idToken == null && authz?.accessToken == null) {
        throw const AuthFailedException(
          userMessage: 'Não foi possível obter credenciais do Google.',
        );
      }
      return GoogleAuthProvider.credential(
        idToken: idToken,
        accessToken: authz?.accessToken,
      );
    } on GoogleSignInException catch (error) {
      if (error.code == GoogleSignInExceptionCode.canceled ||
          error.code == GoogleSignInExceptionCode.interrupted) {
        throw const AuthCancelledException();
      }
      throw AuthFailedException(
        code: error.code.name,
        userMessage: 'Falha ao autenticar com o Google. Tente novamente.',
      );
    }
  }

  Future<OAuthCredential> _buildAppleCredential() async {
    try {
      final rawNonce = generateNonce();
      final hashedNonce = sha256.convert(utf8.encode(rawNonce)).toString();
      final appleCred = await SignInWithApple.getAppleIDCredential(
        scopes: [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
        nonce: hashedNonce,
      );
      return OAuthProvider('apple.com').credential(
        idToken: appleCred.identityToken,
        accessToken: appleCred.authorizationCode,
        rawNonce: rawNonce,
      );
    } on SignInWithAppleAuthorizationException catch (error) {
      if (error.code == AuthorizationErrorCode.canceled) {
        throw const AuthCancelledException();
      }
      throw AuthFailedException(
        code: error.code.name,
        userMessage: 'Falha ao autenticar com a Apple. Tente novamente.',
      );
    }
  }

  AuthenticatedCloudUser _mapUser(UserCredential result) {
    final user = result.user;
    if (user == null) {
      throw const AuthFailedException(
        userMessage: 'Usuário autenticado não retornado pelo servidor.',
      );
    }
    return AuthenticatedCloudUser(
      uid: user.uid,
      email: user.email,
      displayName: user.displayName,
    );
  }

  AuthFailedException _mapFirebaseAuthException(FirebaseAuthException error) {
    final message = switch (error.code) {
      'invalid-email' => 'Informe um e-mail válido.',
      'wrong-password' || 'invalid-credential' => 'E-mail ou senha incorretos.',
      'user-not-found' => 'Nenhuma conta encontrada para este e-mail.',
      'email-already-in-use' => 'Este e-mail já está em uso.',
      'weak-password' => 'Escolha uma senha mais forte (mínimo 6 caracteres).',
      'network-request-failed' =>
        'Sem conexão para autenticar. Verifique sua internet.',
      _ => 'Não foi possível concluir a autenticação.',
    };
    return AuthFailedException(code: error.code, userMessage: message);
  }

  @override
  Future<AuthenticatedCloudUser> signInWithGoogle() async {
    final auth = await _auth();
    final credential = await _buildGoogleCredential();
    try {
      return _mapUser(await auth.signInWithCredential(credential));
    } on FirebaseAuthException catch (error) {
      throw _mapFirebaseAuthException(error);
    }
  }

  @override
  Future<AuthenticatedCloudUser> signInWithApple() async {
    final auth = await _auth();
    final credential = await _buildAppleCredential();
    try {
      return _mapUser(await auth.signInWithCredential(credential));
    } on FirebaseAuthException catch (error) {
      throw _mapFirebaseAuthException(error);
    }
  }

  @override
  Future<AuthenticatedCloudUser> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final auth = await _auth();
    try {
      return _mapUser(
        await auth.signInWithEmailAndPassword(
          email: email.trim(),
          password: password,
        ),
      );
    } on FirebaseAuthException catch (error) {
      throw _mapFirebaseAuthException(error);
    }
  }

  @override
  Future<AuthenticatedCloudUser> createAccountWithEmail({
    required String email,
    required String password,
  }) async {
    final auth = await _auth();
    try {
      return _mapUser(
        await auth.createUserWithEmailAndPassword(
          email: email.trim(),
          password: password,
        ),
      );
    } on FirebaseAuthException catch (error) {
      throw _mapFirebaseAuthException(error);
    }
  }

  @override
  Future<void> reauthenticateWithGoogle() async {
    final auth = await _auth();
    final user = auth.currentUser;
    if (user == null) {
      throw const SyncAuthExpiredException();
    }
    final credential = await _buildGoogleCredential();
    try {
      await user.reauthenticateWithCredential(credential);
    } on FirebaseAuthException catch (error) {
      throw _mapFirebaseAuthException(error);
    }
  }

  @override
  Future<void> reauthenticateWithApple() async {
    final auth = await _auth();
    final user = auth.currentUser;
    if (user == null) {
      throw const SyncAuthExpiredException();
    }
    final credential = await _buildAppleCredential();
    try {
      await user.reauthenticateWithCredential(credential);
    } on FirebaseAuthException catch (error) {
      throw _mapFirebaseAuthException(error);
    }
  }

  @override
  Future<void> reauthenticateWithEmail({
    required String email,
    required String password,
  }) async {
    final auth = await _auth();
    final user = auth.currentUser;
    if (user == null) {
      throw const SyncAuthExpiredException();
    }
    final credential = EmailAuthProvider.credential(
      email: email.trim(),
      password: password,
    );
    try {
      await user.reauthenticateWithCredential(credential);
    } on FirebaseAuthException catch (error) {
      throw _mapFirebaseAuthException(error);
    }
  }

  @override
  Future<void> signOut() async {
    if (!_initializer.isInitialized) return;
    final auth = await _auth();
    await auth.signOut();
    if (_googleSignInInitialized) {
      await GoogleSignIn.instance.signOut();
    }
  }
}

/// Firebase Cloud Functions gateway pinned to `southamerica-east1`.
class FirebaseAccountantFunctionsGateway
    implements AccountantFunctionsGateway {
  FirebaseAccountantFunctionsGateway({
    required LazyFirebaseInitializer initializer,
    required AppFlavor flavor,
  }) : _initializer = initializer,
       _flavor = flavor;

  final LazyFirebaseInitializer _initializer;
  final AppFlavor _flavor;

  Future<FirebaseFunctions> _functions() async {
    final app = await _initializer.ensureInitialized(_flavor);
    return FirebaseFunctions.instanceFor(
      app: app,
      region: LazyFirebaseInitializer.functionsRegion,
    );
  }

  Never _mapFunctionsError(FirebaseFunctionsException error) {
    final details = error.details;
    final reason = details is Map ? details['reason'] as String? : null;

    if (error.code == 'unauthenticated') {
      throw const AccountantLinkException(
        reason: AccountantLinkErrorReason.unauthenticated,
        userMessage: 'Entre na sua conta para continuar.',
      );
    }
    if (error.code == 'not-found') {
      throw const AccountantLinkException(
        reason: AccountantLinkErrorReason.notFound,
        userMessage: 'Código de contador não encontrado.',
      );
    }
    if (error.code == 'failed-precondition') {
      if (reason == 'inactive_plan') {
        throw const AccountantLinkException(
          reason: AccountantLinkErrorReason.inactivePlan,
          userMessage: 'Este contador não está com o plano ativo no momento.',
        );
      }
      if (reason == 'capacity_reached') {
        throw const AccountantLinkException(
          reason: AccountantLinkErrorReason.capacityReached,
          userMessage:
              'Este escritório atingiu o limite de clientes no momento. '
              'Entre em contato com seu contador.',
        );
      }
    }
    if (error.code == 'unavailable' || error.code == 'deadline-exceeded') {
      throw const AccountantLinkException(
        reason: AccountantLinkErrorReason.network,
        userMessage: 'Sem conexão no momento. Tente novamente em instantes.',
      );
    }
    throw const AccountantLinkException(
      reason: AccountantLinkErrorReason.unknown,
      userMessage: 'Não foi possível concluir a operação com o contador.',
    );
  }

  @override
  Future<ValidatedAccountantResult> validateInviteCode(String code) async {
    final functions = await _functions();
    try {
      final result = await functions
          .httpsCallable('validateInviteCode')
          .call<Map<String, dynamic>>({'code': code.trim().toUpperCase()});
      final data = Map<String, dynamic>.from(result.data);
      return ValidatedAccountantResult(
        accountantId: data['accountantId'] as String,
        displayName: data['displayName'] as String,
        crc: data['crc'] as String,
      );
    } on FirebaseFunctionsException catch (error) {
      _mapFunctionsError(error);
    }
  }

  @override
  Future<LinkAccountantResult> linkAccountant({
    required String code,
    required String consentVersion,
  }) async {
    final functions = await _functions();
    try {
      final result = await functions
          .httpsCallable('linkAccountant')
          .call<Map<String, dynamic>>({
            'code': code.trim().toUpperCase(),
            'consentVersion': consentVersion,
          });
      final data = Map<String, dynamic>.from(result.data);
      return LinkAccountantResult(
        activeAccountantId: data['activeAccountantId'] as String,
        displayName: data['displayName'] as String,
        crc: data['crc'] as String,
        consentVersion: data['consentVersion'] as String,
        linkedAt: DateTime.parse(data['linkedAt'] as String).toLocal(),
        consentAcceptedAt: DateTime.parse(
          data['consentAcceptedAt'] as String,
        ).toLocal(),
      );
    } on FirebaseFunctionsException catch (error) {
      _mapFunctionsError(error);
    }
  }

  @override
  Future<void> unlinkAccountant() async {
    final functions = await _functions();
    try {
      await functions.httpsCallable('unlinkAccountant').call<dynamic>();
    } on FirebaseFunctionsException catch (error) {
      _mapFunctionsError(error);
    }
  }

  @override
  Future<void> deleteClientAccount() async {
    final functions = await _functions();
    try {
      await functions.httpsCallable('deleteClientAccount').call<dynamic>();
    } on FirebaseFunctionsException catch (error) {
      if (error.code == 'failed-precondition') {
        final details = error.details;
        final reason = details is Map ? details['reason'] as String? : null;
        if (reason == 'requires-recent-login') {
          throw const RequiresRecentLoginException();
        }
      }
      _mapFunctionsError(error);
    }
  }
}

/// Firestore + Cloud Storage implementation of [SyncCloudGateway].
class FirebaseSyncCloudGateway implements SyncCloudGateway {
  FirebaseSyncCloudGateway({
    required LazyFirebaseInitializer initializer,
    required AppFlavor flavor,
  }) : _initializer = initializer,
       _flavor = flavor;

  final LazyFirebaseInitializer _initializer;
  final AppFlavor _flavor;

  static const Set<String> _timestampKeys = {
    'date',
    'birthDate',
    'createdAt',
    'updatedAt',
    'deletedAt',
    'completedAt',
  };

  Future<FirebaseFirestore> _firestore() async {
    final app = await _initializer.ensureInitialized(_flavor);
    return FirebaseFirestore.instanceFor(app: app);
  }

  Future<FirebaseStorage> _storage() async {
    final app = await _initializer.ensureInitialized(_flavor);
    return FirebaseStorage.instanceFor(app: app);
  }

  Map<String, dynamic> _toFirestorePayload(Map<String, dynamic> data) {
    final mapped = <String, dynamic>{};
    for (final entry in data.entries) {
      final value = entry.value;
      if (_timestampKeys.contains(entry.key) && value is String) {
        mapped[entry.key] = Timestamp.fromDate(DateTime.parse(value).toUtc());
      } else {
        mapped[entry.key] = value;
      }
    }
    return mapped;
  }

  Never _rethrowIfAuthExpired(FirebaseException error) {
    if (error.code == 'unauthenticated' ||
        error.code == 'permission-denied' ||
        error.code == 'unauthorized') {
      throw const SyncAuthExpiredException();
    }
    throw error;
  }

  @override
  Future<void> upsertExpense({
    required String clientUid,
    required String expenseId,
    required Map<String, dynamic> data,
  }) async {
    final db = await _firestore();
    try {
      await db
          .collection('users')
          .doc(clientUid)
          .collection('expenses')
          .doc(expenseId)
          .set(_toFirestorePayload(data));
    } on FirebaseException catch (error) {
      _rethrowIfAuthExpired(error);
    }
  }

  @override
  Future<void> upsertReceipt({
    required String clientUid,
    required String receiptId,
    required Map<String, dynamic> data,
  }) async {
    final db = await _firestore();
    try {
      await db
          .collection('users')
          .doc(clientUid)
          .collection('receipts')
          .doc(receiptId)
          .set(_toFirestorePayload(data));
    } on FirebaseException catch (error) {
      _rethrowIfAuthExpired(error);
    }
  }

  @override
  Future<void> uploadReceiptFile({
    required String clientUid,
    required String storagePath,
    required String localPath,
    required String mimeType,
  }) async {
    final storage = await _storage();
    try {
      await storage
          .ref(storagePath)
          .putFile(File(localPath), SettableMetadata(contentType: mimeType));
    } on FirebaseException catch (error) {
      _rethrowIfAuthExpired(error);
    }
  }

  @override
  Future<void> upsertDependent({
    required String clientUid,
    required String dependentId,
    required Map<String, dynamic> data,
  }) async {
    final db = await _firestore();
    try {
      await db
          .collection('users')
          .doc(clientUid)
          .collection('dependents')
          .doc(dependentId)
          .set(_toFirestorePayload(data));
    } on FirebaseException catch (error) {
      _rethrowIfAuthExpired(error);
    }
  }

  @override
  Future<void> upsertMonthlyCheckin({
    required String clientUid,
    required String yearMonth,
    required Map<String, dynamic> data,
  }) async {
    final db = await _firestore();
    try {
      await db
          .collection('users')
          .doc(clientUid)
          .collection('monthly_checkins')
          .doc(yearMonth)
          .set(_toFirestorePayload(data));
    } on FirebaseException catch (error) {
      _rethrowIfAuthExpired(error);
    }
  }

  @override
  Future<void> deleteMonthlyCheckin({
    required String clientUid,
    required String yearMonth,
  }) async {
    final db = await _firestore();
    try {
      await db
          .collection('users')
          .doc(clientUid)
          .collection('monthly_checkins')
          .doc(yearMonth)
          .delete();
    } on FirebaseException catch (error) {
      _rethrowIfAuthExpired(error);
    }
  }

  @override
  Future<void> upsertTaxProfile({
    required String clientUid,
    required Map<String, int> grossIncomeByYear,
  }) async {
    final db = await _firestore();
    try {
      await db.collection('users').doc(clientUid).set({
        'taxProfile': {'grossIncomeByYear': grossIncomeByYear},
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } on FirebaseException catch (error) {
      _rethrowIfAuthExpired(error);
    }
  }

  @override
  Future<CloudFiscalYearConfig?> fetchFiscalYearConfig(int year) async {
    final db = await _firestore();
    final yearDoc = await db
        .collection('config')
        .doc('fiscalYears')
        .collection('years')
        .doc('$year')
        .get();
    if (yearDoc.exists && yearDoc.data() != null) {
      return _parseFiscalConfig(year, yearDoc.data()!);
    }

    final rootDoc = await db.collection('config').doc('fiscalYears').get();
    final yearsMap = rootDoc.data()?['years'];
    if (yearsMap is Map && yearsMap['$year'] is Map) {
      final raw = Map<String, dynamic>.from(yearsMap['$year'] as Map);
      return _parseFiscalConfig(year, raw);
    }
    return null;
  }

  CloudFiscalYearConfig _parseFiscalConfig(
    int year,
    Map<String, dynamic> raw,
  ) {
    final updatedAtRaw = raw['updatedAt'];
    final updatedAtIso = switch (updatedAtRaw) {
      Timestamp() => updatedAtRaw.toDate().toUtc().toIso8601String(),
      String() => updatedAtRaw,
      _ => null,
    };
    return CloudFiscalYearConfig.fromJson({
      ...raw,
      'year': raw['year'] ?? year,
      'updatedAt': ?updatedAtIso,
    });
  }
}

/// Firestore implementation of [ReviewCloudGateway].
class FirebaseReviewCloudGateway implements ReviewCloudGateway {
  FirebaseReviewCloudGateway({
    required LazyFirebaseInitializer initializer,
    required AppFlavor flavor,
  }) : _initializer = initializer,
       _flavor = flavor;

  final LazyFirebaseInitializer _initializer;
  final AppFlavor _flavor;

  Future<FirebaseFirestore> _firestore() async {
    final app = await _initializer.ensureInitialized(_flavor);
    return FirebaseFirestore.instanceFor(app: app);
  }

  ExpenseReview _parseReview(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    final updatedAtRaw = data['updatedAt'];
    final reviewedAt = switch (updatedAtRaw) {
      Timestamp() => updatedAtRaw.toDate().toLocal(),
      String() => DateTime.parse(updatedAtRaw).toLocal(),
      _ => DateTime.now(),
    };
    final suggestedRaw = data['suggestedCategory'] as String?;
    DeductionCategory? suggestedCategory;
    if (suggestedRaw != null) {
      for (final category in DeductionCategory.values) {
        if (category.name == suggestedRaw) {
          suggestedCategory = category;
          break;
        }
      }
    }

    return ExpenseReview(
      expenseId: doc.id,
      accountantId: (data['accountantId'] as String?) ?? '',
      status: ExpenseReviewStatus.fromValue(data['status'] as String?),
      reviewedAt: reviewedAt,
      note: data['note'] as String?,
      suggestedCategory: suggestedCategory,
    );
  }

  @override
  Stream<List<ExpenseReview>> watchReviews(String clientUid) async* {
    final db = await _firestore();
    yield* db
        .collection('users')
        .doc(clientUid)
        .collection('reviews')
        .snapshots()
        .map((snap) => snap.docs.map(_parseReview).toList(growable: false));
  }

  @override
  Future<List<ExpenseReview>> fetchReviews(String clientUid) async {
    final db = await _firestore();
    final snap = await db
        .collection('users')
        .doc(clientUid)
        .collection('reviews')
        .get();
    return snap.docs.map(_parseReview).toList(growable: false);
  }
}
