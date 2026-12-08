import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:deduzai/core/domain/models/category.dart';
import 'package:deduzai/features/accountant_sync/data/accountant_cloud_gateways.dart';
import 'package:deduzai/features/accountant_sync/domain/accountant_sync_exceptions.dart';
import 'package:deduzai/features/accountant_sync/domain/models/cloud_fiscal_year_config.dart';
import 'package:deduzai/features/accountant_sync/domain/models/expense_review.dart';
import 'package:http/http.dart' as http;

const Set<String> _defaultTimestampKeys = {
  'date',
  'birthDate',
  'createdAt',
  'updatedAt',
  'deletedAt',
  'completedAt',
  'linkedAt',
  'consentAcceptedAt',
};

/// Resolved Firebase Emulator Suite endpoints and project configuration.
class EmulatorEndpointConfig {
  const EmulatorEndpointConfig({
    required this.authHost,
    required this.firestoreHost,
    required this.storageHost,
    required this.functionsHost,
    required this.projectId,
    required this.region,
    required this.storageBucket,
  });

  factory EmulatorEndpointConfig.fromEnvironment() {
    final env = Platform.environment;
    final projectId = _nonEmpty(env['GCLOUD_PROJECT']) ?? 'demo-deduzai-dev';
    return EmulatorEndpointConfig(
      authHost: _normalizeHost(
        env['FIREBASE_AUTH_EMULATOR_HOST'],
        '127.0.0.1:9099',
      ),
      firestoreHost: _normalizeHost(
        env['FIRESTORE_EMULATOR_HOST'],
        '127.0.0.1:8080',
      ),
      storageHost: _normalizeHost(
        env['FIREBASE_STORAGE_EMULATOR_HOST'],
        '127.0.0.1:9199',
      ),
      functionsHost: _normalizeHost(
        env['FIREBASE_FUNCTIONS_EMULATOR_HOST'],
        '127.0.0.1:5001',
      ),
      projectId: projectId,
      region: 'southamerica-east1',
      storageBucket: _resolveStorageBucket(env, projectId),
    );
  }

  final String authHost;
  final String firestoreHost;
  final String storageHost;
  final String functionsHost;
  final String projectId;
  final String region;
  final String storageBucket;

  String get firestoreDocumentsBase =>
      'http://$firestoreHost/v1/projects/$projectId/'
      'databases/(default)/documents';

  static String? _nonEmpty(String? raw) {
    final trimmed = raw?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    return trimmed;
  }

  static String _normalizeHost(String? raw, String fallback) {
    final trimmed = raw?.trim() ?? '';
    if (trimmed.isEmpty) return fallback;
    return trimmed
        .replaceFirst(RegExp('^https?://'), '')
        .replaceAll(RegExp(r'/+$'), '');
  }

  static String _resolveStorageBucket(
    Map<String, String> env,
    String projectId,
  ) {
    final rawConfig = env['FIREBASE_CONFIG'];
    if (rawConfig != null && rawConfig.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(rawConfig);
        if (decoded is Map && decoded['storageBucket'] is String) {
          final bucket = (decoded['storageBucket'] as String).trim();
          if (bucket.isNotEmpty) return bucket;
        }
      } on FormatException {
        // Ignore malformed FIREBASE_CONFIG and use emulator default bucket.
      }
    }
    return '$projectId.appspot.com';
  }
}

/// Authenticated user session returned by emulator Auth helpers.
class EmulatorAuthSession {
  const EmulatorAuthSession({
    required this.uid,
    required this.email,
    required this.idToken,
    required this.refreshToken,
  });

  final String uid;
  final String email;
  final String idToken;
  final String refreshToken;
}

/// REST-backed [AccountantAuthGateway] targeting the Firebase Auth Emulator.
class EmulatorAuthGateway implements AccountantAuthGateway {
  EmulatorAuthGateway({
    EmulatorEndpointConfig? config,
    http.Client? httpClient,
  }) : config = config ?? EmulatorEndpointConfig.fromEnvironment(),
       _client = httpClient ?? http.Client(),
       _ownsClient = httpClient == null;

  final EmulatorEndpointConfig config;
  final http.Client _client;
  final bool _ownsClient;

  String? _idToken;
  String? _uid;
  String? _email;
  String? _refreshToken;
  AuthenticatedCloudUser? _currentUser;

  String? get idToken => _idToken;
  String? get uid => _uid;
  String? get email => _email;
  String? get refreshToken => _refreshToken;

  @override
  AuthenticatedCloudUser? get currentUser => _currentUser;

  void close() {
    if (_ownsClient) {
      _client.close();
    }
  }

  @override
  Future<AuthenticatedCloudUser> signInWithGoogle() =>
      throw const AuthFailedException(
        code: 'unsupported-in-emulator-test',
        userMessage: 'Use autenticação por e-mail nos testes de emulador.',
      );

  @override
  Future<AuthenticatedCloudUser> signInWithApple() =>
      throw const AuthFailedException(
        code: 'unsupported-in-emulator-test',
        userMessage: 'Use autenticação por e-mail nos testes de emulador.',
      );

  @override
  Future<void> reauthenticateWithGoogle() => throw const AuthFailedException(
    code: 'unsupported-in-emulator-test',
    userMessage: 'Use autenticação por e-mail nos testes de emulador.',
  );

  @override
  Future<void> reauthenticateWithApple() => throw const AuthFailedException(
    code: 'unsupported-in-emulator-test',
    userMessage: 'Use autenticação por e-mail nos testes de emulador.',
  );

  @override
  Future<AuthenticatedCloudUser> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final session = await _signInWithPassword(
      email: email.trim(),
      password: password,
    );
    return _setActiveSession(session);
  }

  @override
  Future<AuthenticatedCloudUser> createAccountWithEmail({
    required String email,
    required String password,
  }) async {
    final session = await _signUpWithPassword(
      email: email.trim(),
      password: password,
    );
    return _setActiveSession(session);
  }

  @override
  Future<void> reauthenticateWithEmail({
    required String email,
    required String password,
  }) async {
    if (_uid == null) {
      throw const SyncAuthExpiredException();
    }
    final session = await _signInWithPassword(
      email: email.trim(),
      password: password,
    );
    if (session.uid != _uid) {
      throw const AuthFailedException(
        code: 'user-mismatch',
        userMessage: 'As credenciais pertencem a outra conta.',
      );
    }
    _setActiveSession(session);
  }

  @override
  Future<void> signOut() async {
    _idToken = null;
    _uid = null;
    _email = null;
    _refreshToken = null;
    _currentUser = null;
  }

  /// Creates an accountant user with custom claims in the Auth Emulator without
  /// modifying the active taxpayer session stored on this gateway.
  Future<EmulatorAuthSession> createUserWithCustomClaims({
    required String email,
    required String password,
    required Map<String, Object?> customClaims,
  }) async {
    final normalizedEmail = email.trim();
    final created = await _signUpWithPassword(
      email: normalizedEmail,
      password: password,
    );

    final updateUri = Uri.parse(
      'http://${config.authHost}/identitytoolkit.googleapis.com/v1/'
      'accounts:update',
    );
    final updateResponse = await _client.post(
      updateUri,
      headers: const {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer owner',
      },
      body: jsonEncode({
        'localId': created.uid,
        'customAttributes': jsonEncode(customClaims),
      }),
    );
    if (updateResponse.statusCode < 200 || updateResponse.statusCode >= 300) {
      throw AuthFailedException(
        code: 'custom-claims-failed',
        userMessage:
            'Falha ao aplicar claims (${updateResponse.statusCode}): '
            '${updateResponse.body}',
      );
    }

    return _signInWithPassword(email: normalizedEmail, password: password);
  }

  AuthenticatedCloudUser _setActiveSession(EmulatorAuthSession session) {
    _idToken = session.idToken;
    _uid = session.uid;
    _email = session.email;
    _refreshToken = session.refreshToken;
    final user = AuthenticatedCloudUser(uid: session.uid, email: session.email);
    _currentUser = user;
    return user;
  }

  Future<EmulatorAuthSession> _signUpWithPassword({
    required String email,
    required String password,
  }) => _postIdentityToolkit('accounts:signUp', {
    'email': email,
    'password': password,
    'returnSecureToken': true,
  });

  Future<EmulatorAuthSession> _signInWithPassword({
    required String email,
    required String password,
  }) => _postIdentityToolkit('accounts:signInWithPassword', {
    'email': email,
    'password': password,
    'returnSecureToken': true,
  });

  Future<EmulatorAuthSession> _postIdentityToolkit(
    String action,
    Map<String, Object?> payload,
  ) async {
    final uri = Uri.parse(
      'http://${config.authHost}/identitytoolkit.googleapis.com/v1/'
      '$action?key=fake-api-key',
    );
    final response = await _client.post(
      uri,
      headers: const {'Content-Type': 'application/json'},
      body: jsonEncode(payload),
    );
    final decoded = _decodeJsonMap(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final errorMap = decoded['error'];
      final rawCode = errorMap is Map ? errorMap['message'] as String? : null;
      throw _mapAuthEmulatorError(rawCode);
    }
    return EmulatorAuthSession(
      uid: decoded['localId'] as String,
      email: (decoded['email'] as String?) ?? '',
      idToken: decoded['idToken'] as String,
      refreshToken: (decoded['refreshToken'] as String?) ?? '',
    );
  }

  AuthFailedException _mapAuthEmulatorError(String? rawCode) {
    final normalized = (rawCode ?? '').trim();
    if (normalized == 'EMAIL_NOT_FOUND') {
      return const AuthFailedException(
        code: 'user-not-found',
        userMessage: 'Nenhuma conta encontrada para este e-mail.',
      );
    }
    if (normalized == 'INVALID_PASSWORD' ||
        normalized == 'INVALID_LOGIN_CREDENTIALS') {
      return const AuthFailedException(
        code: 'wrong-password',
        userMessage: 'E-mail ou senha incorretos.',
      );
    }
    if (normalized == 'EMAIL_EXISTS') {
      return const AuthFailedException(
        code: 'email-already-in-use',
        userMessage: 'Este e-mail já está em uso.',
      );
    }
    if (normalized == 'INVALID_EMAIL') {
      return const AuthFailedException(
        code: 'invalid-email',
        userMessage: 'Informe um e-mail válido.',
      );
    }
    if (normalized.startsWith('WEAK_PASSWORD')) {
      return const AuthFailedException(
        code: 'weak-password',
        userMessage: 'Escolha uma senha mais forte (mínimo 6 caracteres).',
      );
    }
    return AuthFailedException(
      code: normalized.isEmpty ? 'auth-error' : normalized,
      userMessage: 'Não foi possível concluir a autenticação.',
    );
  }
}

/// HTTP-backed [AccountantFunctionsGateway] targeting Cloud Functions Emulator.
class EmulatorFunctionsGateway implements AccountantFunctionsGateway {
  EmulatorFunctionsGateway({
    required EmulatorAuthGateway authGateway,
    EmulatorEndpointConfig? config,
    http.Client? httpClient,
  }) : _authGateway = authGateway,
       config = config ?? EmulatorEndpointConfig.fromEnvironment(),
       _client = httpClient ?? http.Client(),
       _ownsClient = httpClient == null;

  final EmulatorAuthGateway _authGateway;
  final EmulatorEndpointConfig config;
  final http.Client _client;
  final bool _ownsClient;

  void close() {
    if (_ownsClient) {
      _client.close();
    }
  }

  @override
  Future<ValidatedAccountantResult> validateInviteCode(String code) async {
    final data = await _callFunction(
      'validateInviteCode',
      data: {'code': code.trim().toUpperCase()},
    );
    return ValidatedAccountantResult(
      accountantId: data['accountantId'] as String,
      displayName: data['displayName'] as String,
      crc: data['crc'] as String,
    );
  }

  @override
  Future<LinkAccountantResult> linkAccountant({
    required String code,
    required String consentVersion,
  }) async {
    final data = await _callFunction(
      'linkAccountant',
      data: {
        'code': code.trim().toUpperCase(),
        'consentVersion': consentVersion,
      },
    );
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
  }

  @override
  Future<void> unlinkAccountant() => _callFunction('unlinkAccountant');

  @override
  Future<void> deleteClientAccount() =>
      _callFunction('deleteClientAccount', checkRecentLogin: true);

  Future<Map<String, dynamic>> _callFunction(
    String name, {
    Map<String, dynamic> data = const {},
    bool checkRecentLogin = false,
  }) async {
    final uri = Uri.parse(
      'http://${config.functionsHost}/${config.projectId}/${config.region}/'
      '$name',
    );
    final token = _authGateway.idToken;
    final headers = <String, String>{
      'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };

    final http.Response response;
    try {
      response = await _client.post(
        uri,
        headers: headers,
        body: jsonEncode({'data': data}),
      );
    } on SocketException {
      throw const AccountantLinkException(
        reason: AccountantLinkErrorReason.network,
        userMessage: 'Sem conexão no momento. Tente novamente em instantes.',
      );
    }

    final decoded = _decodeJsonMap(response.body);
    final error = decoded['error'];
    if (error is Map ||
        response.statusCode < 200 ||
        response.statusCode >= 300) {
      final errorMap = error is Map
          ? Map<String, dynamic>.from(error)
          : const <String, dynamic>{};
      final status = errorMap['status'] as String?;
      final details = errorMap['details'];
      final reason = details is Map ? details['reason'] as String? : null;

      if (checkRecentLogin &&
          status == 'FAILED_PRECONDITION' &&
          reason == 'requires-recent-login') {
        throw const RequiresRecentLoginException();
      }
      _throwMappedFunctionsError(status: status, reason: reason);
    }

    final result = decoded['result'];
    if (result is Map) {
      return Map<String, dynamic>.from(result);
    }
    return const <String, dynamic>{};
  }

  Never _throwMappedFunctionsError({
    required String? status,
    required String? reason,
  }) {
    if (status == 'UNAUTHENTICATED') {
      throw const AccountantLinkException(
        reason: AccountantLinkErrorReason.unauthenticated,
        userMessage: 'Entre na sua conta para continuar.',
      );
    }
    if (status == 'NOT_FOUND') {
      throw const AccountantLinkException(
        reason: AccountantLinkErrorReason.notFound,
        userMessage: 'Código de contador não encontrado.',
      );
    }
    if (status == 'FAILED_PRECONDITION') {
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
    if (status == 'UNAVAILABLE' || status == 'DEADLINE_EXCEEDED') {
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
}

/// REST-backed [SyncCloudGateway] hitting Firestore & Storage Emulators with
/// real user Bearer tokens so Security Rules are genuinely enforced.
class EmulatorSyncCloudGateway implements SyncCloudGateway {
  EmulatorSyncCloudGateway({
    required EmulatorAuthGateway authGateway,
    EmulatorEndpointConfig? config,
    http.Client? httpClient,
  }) : _authGateway = authGateway,
       config = config ?? EmulatorEndpointConfig.fromEnvironment(),
       _client = httpClient ?? http.Client(),
       _ownsClient = httpClient == null;

  final EmulatorAuthGateway _authGateway;
  final EmulatorEndpointConfig config;
  final http.Client _client;
  final bool _ownsClient;

  void close() {
    if (_ownsClient) {
      _client.close();
    }
  }

  @override
  Future<void> upsertExpense({
    required String clientUid,
    required String expenseId,
    required Map<String, dynamic> data,
  }) => _patchDocument(
    path: 'users/$clientUid/expenses/$expenseId',
    fields: data,
  );

  @override
  Future<void> upsertReceipt({
    required String clientUid,
    required String receiptId,
    required Map<String, dynamic> data,
  }) => _patchDocument(
    path: 'users/$clientUid/receipts/$receiptId',
    fields: data,
  );

  @override
  Future<void> upsertDependent({
    required String clientUid,
    required String dependentId,
    required Map<String, dynamic> data,
  }) => _patchDocument(
    path: 'users/$clientUid/dependents/$dependentId',
    fields: data,
  );

  @override
  Future<void> upsertMonthlyCheckin({
    required String clientUid,
    required String yearMonth,
    required Map<String, dynamic> data,
  }) => _patchDocument(
    path: 'users/$clientUid/monthly_checkins/$yearMonth',
    fields: data,
  );

  @override
  Future<void> deleteMonthlyCheckin({
    required String clientUid,
    required String yearMonth,
  }) async {
    final uri = Uri.parse(
      '${config.firestoreDocumentsBase}/users/$clientUid/'
      'monthly_checkins/$yearMonth',
    );
    final response = await _client.delete(uri, headers: _authHeaders());
    if (response.statusCode == 401 || response.statusCode == 403) {
      throw const SyncAuthExpiredException();
    }
    if (response.statusCode == 404) return;
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw HttpException(
        'Failed deleting monthly_checkin ($yearMonth): '
        '${response.statusCode} ${response.body}',
        uri: uri,
      );
    }
  }

  @override
  Future<void> upsertTaxProfile({
    required String clientUid,
    required Map<String, int> grossIncomeByYear,
  }) => _patchDocument(
    path: 'users/$clientUid',
    fields: {
      'taxProfile': {'grossIncomeByYear': grossIncomeByYear},
      'updatedAt': DateTime.now().toUtc(),
    },
    updateMaskFieldPaths: const ['taxProfile', 'updatedAt'],
  );

  @override
  Future<void> uploadReceiptFile({
    required String clientUid,
    required String storagePath,
    required String localPath,
    required String mimeType,
  }) async {
    final bytes = await File(localPath).readAsBytes();
    final response = await _uploadMultipartStorageObject(
      client: _client,
      config: config,
      storagePath: storagePath,
      bytes: bytes,
      mimeType: mimeType,
      idToken: _authGateway.idToken,
    );
    if (response.statusCode == 401 || response.statusCode == 403) {
      throw const SyncAuthExpiredException();
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw HttpException(
        'Storage upload failed ($storagePath): '
        '${response.statusCode} ${response.body}',
      );
    }
  }

  @override
  Future<CloudFiscalYearConfig?> fetchFiscalYearConfig(int year) async {
    final yearUri = Uri.parse(
      '${config.firestoreDocumentsBase}/config/fiscalYears/years/$year',
    );
    final yearResp = await _client.get(yearUri);
    if (yearResp.statusCode == 200) {
      final raw = _decodeFirestoreDocumentBody(yearResp.body);
      return _parseFiscalConfig(year, raw);
    }

    final rootUri = Uri.parse(
      '${config.firestoreDocumentsBase}/config/fiscalYears',
    );
    final rootResp = await _client.get(rootUri);
    if (rootResp.statusCode == 200) {
      final root = _decodeFirestoreDocumentBody(rootResp.body);
      final years = root['years'];
      if (years is Map && years['$year'] is Map) {
        return _parseFiscalConfig(
          year,
          Map<String, dynamic>.from(years['$year'] as Map),
        );
      }
    }
    return null;
  }

  CloudFiscalYearConfig _parseFiscalConfig(
    int year,
    Map<String, dynamic> raw,
  ) => CloudFiscalYearConfig.fromJson({...raw, 'year': raw['year'] ?? year});

  Map<String, String> _authHeaders({bool includeContentType = false}) {
    final token = _authGateway.idToken;
    return {
      if (includeContentType) 'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  Future<void> _patchDocument({
    required String path,
    required Map<String, Object?> fields,
    List<String>? updateMaskFieldPaths,
  }) async {
    final uri = _buildFirestoreDocUri(
      config: config,
      path: path,
      updateMaskFieldPaths: updateMaskFieldPaths,
    );
    final response = await _client.patch(
      uri,
      headers: _authHeaders(includeContentType: true),
      body: jsonEncode({'fields': encodeFirestoreFields(fields)}),
    );
    if (response.statusCode == 401 || response.statusCode == 403) {
      throw const SyncAuthExpiredException();
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw HttpException(
        'Firestore write failed ($path): '
        '${response.statusCode} ${response.body}',
        uri: uri,
      );
    }
  }
}

/// REST-backed [ReviewCloudGateway] reading `users/{uid}/reviews` with the
/// taxpayer's Firebase Auth token.
class EmulatorReviewCloudGateway implements ReviewCloudGateway {
  EmulatorReviewCloudGateway({
    required EmulatorAuthGateway authGateway,
    EmulatorEndpointConfig? config,
    http.Client? httpClient,
    Duration pollInterval = const Duration(milliseconds: 300),
  }) : _authGateway = authGateway,
       config = config ?? EmulatorEndpointConfig.fromEnvironment(),
       _client = httpClient ?? http.Client(),
       _ownsClient = httpClient == null,
       _pollInterval = pollInterval;

  final EmulatorAuthGateway _authGateway;
  final EmulatorEndpointConfig config;
  final http.Client _client;
  final bool _ownsClient;
  final Duration _pollInterval;

  void close() {
    if (_ownsClient) {
      _client.close();
    }
  }

  @override
  Future<List<ExpenseReview>> fetchReviews(String clientUid) async {
    final reviews = <ExpenseReview>[];
    String? nextPageToken;

    do {
      final query = <String, String>{
        'pageSize': '500',
        'pageToken': ?nextPageToken,
      };
      final uri = Uri.parse(
        '${config.firestoreDocumentsBase}/users/$clientUid/reviews',
      ).replace(queryParameters: query);

      final token = _authGateway.idToken;
      final headers = <String, String>{
        if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
      };

      final response = await _client.get(uri, headers: headers);
      if (response.statusCode == 401 || response.statusCode == 403) {
        throw const SyncAuthExpiredException();
      }
      if (response.statusCode == 404) {
        return const <ExpenseReview>[];
      }
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw HttpException(
          'Failed fetching reviews ($clientUid): '
          '${response.statusCode} ${response.body}',
          uri: uri,
        );
      }

      final decoded = _decodeJsonMap(response.body);
      final docs = decoded['documents'];
      if (docs is List) {
        for (final doc in docs) {
          if (doc is Map) {
            reviews.add(_parseReviewDoc(Map<String, dynamic>.from(doc)));
          }
        }
      }
      nextPageToken = decoded['nextPageToken'] as String?;
    } while (nextPageToken != null && nextPageToken.isNotEmpty);

    return reviews;
  }

  @override
  Stream<List<ExpenseReview>> watchReviews(String clientUid) async* {
    yield await fetchReviews(clientUid);
    while (true) {
      await Future<void>.delayed(_pollInterval);
      yield await fetchReviews(clientUid);
    }
  }

  ExpenseReview _parseReviewDoc(Map<String, dynamic> doc) {
    final fullName = (doc['name'] as String?) ?? '';
    final expenseId = fullName.split('/').last;
    final rawFields = doc['fields'];
    final data = rawFields is Map
        ? decodeFirestoreFields(Map<String, dynamic>.from(rawFields))
        : const <String, dynamic>{};

    final updatedAtRaw = data['updatedAt'];
    final reviewedAt = switch (updatedAtRaw) {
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
      expenseId: expenseId,
      accountantId: (data['accountantId'] as String?) ?? '',
      status: ExpenseReviewStatus.fromValue(data['status'] as String?),
      reviewedAt: reviewedAt,
      note: data['note'] as String?,
      suggestedCategory: suggestedCategory,
    );
  }
}

/// Administrative and cross-actor verification helpers for Firebase Emulator
/// integration tests.
class EmulatorHarness {
  EmulatorHarness({
    EmulatorEndpointConfig? config,
    http.Client? httpClient,
  }) : config = config ?? EmulatorEndpointConfig.fromEnvironment(),
       _client = httpClient ?? http.Client(),
       _ownsClient = httpClient == null;

  final EmulatorEndpointConfig config;
  final http.Client _client;
  final bool _ownsClient;

  void close() {
    if (_ownsClient) {
      _client.close();
    }
  }

  /// Clears all Auth accounts, Firestore documents, and Storage objects in the
  /// running Firebase Emulator Suite while preserving loaded Security Rules.
  Future<void> clearAllEmulators() async {
    final authUri = Uri.parse(
      'http://${config.authHost}/emulator/v1/projects/'
      '${config.projectId}/accounts',
    );
    final firestoreUri = Uri.parse(
      'http://${config.firestoreHost}/emulator/v1/projects/'
      '${config.projectId}/databases/(default)/documents',
    );
    final storageUri = Uri.parse('http://${config.storageHost}/internal/reset');

    final responses = await Future.wait([
      _client.delete(authUri),
      _client.delete(firestoreUri),
      _client.post(storageUri),
    ]);
    for (final response in responses) {
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw HttpException(
          'Failed clearing emulator: ${response.statusCode} ${response.body}',
          uri: response.request?.url,
        );
      }
    }
  }

  /// Creates an accountant Auth user with `accountantId` custom claim and
  /// returns a signed-in [EmulatorAuthSession].
  Future<EmulatorAuthSession> createAccountantSession({
    required String email,
    required String password,
    required String accountantId,
  }) async {
    final gateway = EmulatorAuthGateway(config: config, httpClient: _client);
    return gateway.createUserWithCustomClaims(
      email: email,
      password: password,
      customClaims: {'accountantId': accountantId},
    );
  }

  /// Seeds a Firestore document bypassing Security Rules (`Bearer owner`).
  Future<void> seedFirestoreDoc(
    String path,
    Map<String, Object?> fields,
  ) async {
    final status = await writeFirestoreDocAsToken(path, fields, 'owner');
    if (status < 200 || status >= 300) {
      throw HttpException('Failed seeding Firestore doc $path ($status)');
    }
  }

  /// Reads a Firestore document as [idToken] (or unauthenticated when `null`).
  ///
  /// Pass `'owner'` to bypass rules when verifying hard deletion (`404`).
  Future<(int statusCode, Map<String, dynamic>? data)> getFirestoreDocAsToken(
    String path,
    String? idToken,
  ) async {
    final uri = _buildFirestoreDocUri(config: config, path: path);
    final headers = <String, String>{
      if (idToken != null && idToken.isNotEmpty)
        'Authorization': 'Bearer $idToken',
    };
    final response = await _client.get(uri, headers: headers);
    if (response.statusCode != 200) {
      return (response.statusCode, null);
    }
    return (response.statusCode, _decodeFirestoreDocumentBody(response.body));
  }

  /// Writes a Firestore document as [idToken] and returns the HTTP status code.
  Future<int> writeFirestoreDocAsToken(
    String path,
    Map<String, Object?> fields,
    String? idToken,
  ) async {
    final uri = _buildFirestoreDocUri(config: config, path: path);
    final headers = <String, String>{
      'Content-Type': 'application/json',
      if (idToken != null && idToken.isNotEmpty)
        'Authorization': 'Bearer $idToken',
    };
    final response = await _client.patch(
      uri,
      headers: headers,
      body: jsonEncode({'fields': encodeFirestoreFields(fields)}),
    );
    return response.statusCode;
  }

  /// Attempts to download a Storage object using [idToken] and returns HTTP
  /// status code (`200`, `403`, or `404`).
  Future<int> downloadStorageAsToken(
    String storagePath,
    String? idToken,
  ) async {
    final (status, _) = await downloadStorageBytesAsToken(storagePath, idToken);
    return status;
  }

  /// Downloads a Storage object as [idToken] and returns `(statusCode, bytes)`.
  Future<(int statusCode, Uint8List? bytes)> downloadStorageBytesAsToken(
    String storagePath,
    String? idToken,
  ) async {
    final encodedPath = Uri.encodeComponent(storagePath);
    final uri = Uri.parse(
      'http://${config.storageHost}/v0/b/${config.storageBucket}/o/'
      '$encodedPath?alt=media',
    );
    final headers = <String, String>{
      if (idToken != null && idToken.isNotEmpty)
        'Authorization': 'Bearer $idToken',
    };
    final response = await _client.get(uri, headers: headers);
    if (response.statusCode == 200) {
      return (200, response.bodyBytes);
    }
    return (response.statusCode, null);
  }

  /// Uploads bytes to Storage Emulator using [idToken] and returns HTTP status.
  Future<int> uploadStorageAsToken({
    required String storagePath,
    required List<int> bytes,
    required String mimeType,
    String? idToken,
  }) async {
    final response = await _uploadMultipartStorageObject(
      client: _client,
      config: config,
      storagePath: storagePath,
      bytes: bytes,
      mimeType: mimeType,
      idToken: idToken,
    );
    return response.statusCode;
  }

  /// Checks via Auth Emulator admin lookup whether [uid] still exists.
  Future<bool> getAuthUserExists(String uid) async {
    final uri = Uri.parse(
      'http://${config.authHost}/identitytoolkit.googleapis.com/v1/'
      'accounts:lookup',
    );
    final response = await _client.post(
      uri,
      headers: const {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer owner',
      },
      body: jsonEncode({
        'localId': [uid],
      }),
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw HttpException(
        'Failed looking up Auth user ($uid): '
        '${response.statusCode} ${response.body}',
        uri: uri,
      );
    }
    final decoded = _decodeJsonMap(response.body);
    final users = decoded['users'];
    if (users is! List) return false;
    for (final user in users) {
      if (user is Map && user['localId'] == uid) {
        return true;
      }
    }
    return false;
  }
}

Uri _buildFirestoreDocUri({
  required EmulatorEndpointConfig config,
  required String path,
  List<String>? updateMaskFieldPaths,
}) {
  final normalizedPath = path.replaceFirst(RegExp('^/+'), '');
  final baseUri = Uri.parse(
    '${config.firestoreDocumentsBase}/$normalizedPath',
  );
  if (updateMaskFieldPaths == null || updateMaskFieldPaths.isEmpty) {
    return baseUri;
  }
  return baseUri.replace(
    queryParameters: {'updateMask.fieldPaths': updateMaskFieldPaths},
  );
}

Future<http.Response> _uploadMultipartStorageObject({
  required http.Client client,
  required EmulatorEndpointConfig config,
  required String storagePath,
  required List<int> bytes,
  required String mimeType,
  required String? idToken,
}) async {
  const boundary = 'deduzai_multipart_boundary_8f4d2a9c';
  final metadataJson = jsonEncode({'contentType': mimeType});
  final prefix = utf8.encode(
    '--$boundary\r\n'
    'Content-Type: application/json; charset=utf-8\r\n\r\n'
    '$metadataJson\r\n'
    '--$boundary\r\n'
    'Content-Type: $mimeType\r\n\r\n',
  );
  final suffix = utf8.encode('\r\n--$boundary--\r\n');
  final body = BytesBuilder(copy: false)
    ..add(prefix)
    ..add(bytes)
    ..add(suffix);

  final encodedName = Uri.encodeQueryComponent(storagePath);
  final uri = Uri.parse(
    'http://${config.storageHost}/v0/b/${config.storageBucket}/o'
    '?name=$encodedName',
  );
  final headers = <String, String>{
    'X-Goog-Upload-Protocol': 'multipart',
    'Content-Type': 'multipart/related; boundary=$boundary',
    if (idToken != null && idToken.isNotEmpty)
      'Authorization': 'Bearer $idToken',
  };
  return client.post(uri, headers: headers, body: body.takeBytes());
}

/// Converts plain Dart field maps into Firestore REST API `fields` payloads.
Map<String, Object?> encodeFirestoreFields(
  Map<String, Object?> data, {
  Set<String> timestampKeys = _defaultTimestampKeys,
}) {
  final encoded = <String, Object?>{};
  for (final entry in data.entries) {
    encoded[entry.key] = _encodeFirestoreValue(
      entry.key,
      entry.value,
      timestampKeys: timestampKeys,
    );
  }
  return encoded;
}

Map<String, Object?> _encodeFirestoreValue(
  String? key,
  Object? value, {
  required Set<String> timestampKeys,
}) {
  if (value == null) {
    return const {'nullValue': null};
  }
  if (value is DateTime) {
    return {'timestampValue': value.toUtc().toIso8601String()};
  }
  if (value is bool) {
    return {'booleanValue': value};
  }
  if (value is int) {
    return {'integerValue': value.toString()};
  }
  if (value is double) {
    return {'doubleValue': value};
  }
  if (value is String) {
    if (key != null && timestampKeys.contains(key)) {
      final isoUtc = DateTime.parse(value).toUtc().toIso8601String();
      return {'timestampValue': isoUtc};
    }
    return {'stringValue': value};
  }
  if (value is List) {
    return {
      'arrayValue': {
        'values': [
          for (final item in value)
            _encodeFirestoreValue(null, item, timestampKeys: timestampKeys),
        ],
      },
    };
  }
  if (value is Map) {
    return {
      'mapValue': {
        'fields': encodeFirestoreFields(
          Map<String, Object?>.from(value),
          timestampKeys: timestampKeys,
        ),
      },
    };
  }
  return {'stringValue': value.toString()};
}

/// Converts Firestore REST API `fields` maps back into plain Dart values.
Map<String, dynamic> decodeFirestoreFields(Map<String, dynamic> fields) {
  final decoded = <String, dynamic>{};
  for (final entry in fields.entries) {
    decoded[entry.key] = _decodeFirestoreValue(entry.value);
  }
  return decoded;
}

dynamic _decodeFirestoreValue(Object? raw) {
  if (raw is! Map) return raw;
  if (raw.containsKey('nullValue')) return null;
  if (raw.containsKey('booleanValue')) return raw['booleanValue'] as bool;
  if (raw.containsKey('integerValue')) {
    return int.parse(raw['integerValue'].toString());
  }
  if (raw.containsKey('doubleValue')) {
    return (raw['doubleValue'] as num).toDouble();
  }
  if (raw.containsKey('timestampValue')) {
    return raw['timestampValue'] as String;
  }
  if (raw.containsKey('stringValue')) return raw['stringValue'] as String;
  if (raw.containsKey('arrayValue')) {
    final arrayMap = raw['arrayValue'];
    if (arrayMap is Map && arrayMap['values'] is List) {
      return [
        for (final item in arrayMap['values'] as List)
          _decodeFirestoreValue(item),
      ];
    }
    return <dynamic>[];
  }
  if (raw.containsKey('mapValue')) {
    final mapVal = raw['mapValue'];
    if (mapVal is Map && mapVal['fields'] is Map) {
      return decodeFirestoreFields(
        Map<String, dynamic>.from(mapVal['fields'] as Map),
      );
    }
    return <String, dynamic>{};
  }
  return raw;
}

Map<String, dynamic> _decodeFirestoreDocumentBody(String body) {
  final decoded = _decodeJsonMap(body);
  final fields = decoded['fields'];
  if (fields is Map) {
    return decodeFirestoreFields(Map<String, dynamic>.from(fields));
  }
  return const <String, dynamic>{};
}

Map<String, dynamic> _decodeJsonMap(String body) {
  if (body.trim().isEmpty) return const <String, dynamic>{};
  try {
    final decoded = jsonDecode(body);
    if (decoded is Map<String, dynamic>) return decoded;
    if (decoded is Map) return Map<String, dynamic>.from(decoded);
  } on FormatException {
    // Non-JSON response body.
  }
  return const <String, dynamic>{};
}
