import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/database/daos/accountant_link_dao.dart';
import 'package:deduzai/core/database/daos/expense_review_dao.dart';
import 'package:deduzai/core/database/daos/sync_outbox_dao.dart';
import 'package:deduzai/core/database/tables/accountant_link_state_table.dart';
import 'package:deduzai/features/accountant_sync/data/accountant_auth_service.dart';
import 'package:deduzai/features/accountant_sync/data/accountant_cloud_gateways.dart';
import 'package:deduzai/features/accountant_sync/domain/accountant_sync_exceptions.dart';
import 'package:deduzai/features/accountant_sync/domain/models/accountant_link_info.dart';
import 'package:drift/drift.dart';

/// Orchestrates invite validation, LGPD-consented accountant linking,
/// switching, offline-preserving unlinking, and cloud account deletion.
class AccountantLinkService {
  AccountantLinkService({
    required AccountantLinkDao linkDao,
    required SyncOutboxDao outboxDao,
    required ExpenseReviewDao reviewDao,
    required AccountantFunctionsGateway functionsGateway,
    required AccountantAuthService authService,
    Future<void> Function()? onInitialBackfill,
  }) : _linkDao = linkDao,
       _outboxDao = outboxDao,
       _reviewDao = reviewDao,
       _functionsGateway = functionsGateway,
       _authService = authService,
       _onInitialBackfill = onInitialBackfill;

  /// Current LGPD sensitive-data sharing consent version identifier.
  static const String currentConsentVersion = '2026-01';

  final AccountantLinkDao _linkDao;
  final SyncOutboxDao _outboxDao;
  final ExpenseReviewDao _reviewDao;
  final AccountantFunctionsGateway _functionsGateway;
  final AccountantAuthService _authService;
  final Future<void> Function()? _onInitialBackfill;

  /// Trims and uppercases raw invite codes before lookup or persistence.
  static String normalizeInviteCode(String raw) => raw.trim().toUpperCase();

  /// Returns the current persisted accountant link snapshot.
  Future<AccountantLinkInfo> getLinkInfo() async =>
      _mapRowToInfo(await _linkDao.getState());

  /// Watches the persisted accountant link snapshot reactively.
  Stream<AccountantLinkInfo> watchLinkInfo() =>
      _linkDao.watchState().map(_mapRowToInfo);

  /// Whether an active accountant link is currently persisted locally.
  Future<bool> isLinked() => _linkDao.isLinked();

  /// Validates [rawCode] against the `validateInviteCode` callable without
  /// modifying any local state.
  Future<ValidatedAccountantResult> validateInviteCode(String rawCode) {
    final code = normalizeInviteCode(rawCode);
    if (code.isEmpty) {
      throw const AccountantLinkException(
        reason: AccountantLinkErrorReason.notFound,
        userMessage: 'Código de contador não encontrado.',
      );
    }
    return _functionsGateway.validateInviteCode(code);
  }

  /// Activates or switches an accountant link after authentication and consent,
  /// persisting local link state and triggering initial backfill.
  Future<AccountantLinkInfo> linkAccountant({
    required String inviteCode,
    String consentVersion = currentConsentVersion,
    Future<void> Function()? onBackfill,
  }) async {
    final user = _authService.currentUser;
    if (user == null) {
      throw const AccountantLinkException(
        reason: AccountantLinkErrorReason.unauthenticated,
        userMessage: 'Entre na sua conta para continuar.',
      );
    }

    final normalizedCode = normalizeInviteCode(inviteCode);
    if (normalizedCode.isEmpty) {
      throw const AccountantLinkException(
        reason: AccountantLinkErrorReason.notFound,
        userMessage: 'Código de contador não encontrado.',
      );
    }

    final normalizedConsent = consentVersion.trim();
    if (normalizedConsent.isEmpty) {
      throw const AccountantLinkException(
        reason: AccountantLinkErrorReason.unknown,
        userMessage: 'Consentimento LGPD obrigatório para conectar.',
      );
    }

    final existingState = await _linkDao.getState();
    final result = await _functionsGateway.linkAccountant(
      code: normalizedCode,
      consentVersion: normalizedConsent,
    );

    final previousAccountantId = existingState?.activeAccountantId;
    final previousClientUid = existingState?.clientUid;
    final isSwitchingAccountant =
        previousAccountantId != null &&
        previousAccountantId != result.activeAccountantId;
    final isSwitchingClientUid =
        previousClientUid != null && previousClientUid != user.uid;

    await _linkDao.attachedDatabase.transaction(() async {
      if (isSwitchingAccountant) {
        await _reviewDao.clearAll();
        await _outboxDao.resetStuckInFlight();
      } else if (isSwitchingClientUid) {
        await _reviewDao.clearAll();
        await _outboxDao.clearAll();
      }

      await _linkDao.upsertState(
        AccountantLinkStateCompanion(
          id: const Value(1),
          clientUid: Value(user.uid),
          activeAccountantId: Value(result.activeAccountantId),
          accountantName: Value(result.displayName),
          accountantCrc: Value(result.crc),
          inviteCode: Value(normalizedCode),
          consentVersion: Value(result.consentVersion),
          consentAcceptedAt: Value(result.consentAcceptedAt),
          linkedAt: Value(result.linkedAt),
          lastSyncedAt: isSwitchingAccountant || isSwitchingClientUid
              ? const Value(null)
              : Value(existingState?.lastSyncedAt),
          status: const Value(AccountantLinkStatusValues.linked),
        ),
      );
    });

    await (onBackfill ?? _onInitialBackfill)?.call();

    return _mapRowToInfo(await _linkDao.getState());
  }

  /// Revokes the active cloud accountant link while retaining 100% of local
  /// expenses, receipts, dependents, and monthly check-ins offline.
  Future<void> unlinkAccountant() async {
    await _functionsGateway.unlinkAccountant();

    await _linkDao.attachedDatabase.transaction(() async {
      await _outboxDao.clearAll();
      await _reviewDao.clearAll();
      await _linkDao.clear();
    });
  }

  /// Permanently deletes the taxpayer's cloud account, Firestore workspace, and
  /// Storage receipts, clearing local link/sync state while keeping local fiscal
  /// data untouched.
  ///
  /// Lets [RequiresRecentLoginException] propagate before clearing local link
  /// state so the UI can prompt re-authentication and retry cleanly.
  Future<void> deleteCloudAccount() async {
    await _functionsGateway.deleteClientAccount();

    await _linkDao.attachedDatabase.transaction(() async {
      await _outboxDao.clearAll();
      await _reviewDao.clearAll();
      await _linkDao.clear();
    });

    try {
      await _authService.signOut();
    } on Object {
      // Best-effort sign-out: the server has already deleted the cloud user.
    }
  }

  /// Marks the active link as requiring re-authentication while preserving
  /// queued outbox items safely.
  Future<void> markAuthExpired() async {
    final state = await _linkDao.getState();
    if (state != null && state.activeAccountantId != null) {
      await _linkDao.updateStatus(AccountantLinkStatusValues.authExpired);
    }
  }

  /// Restores a previously linked workspace back to `linked` after the user
  /// re-authenticates.
  Future<void> markAuthRestored() async {
    final state = await _linkDao.getState();
    if (state != null && state.activeAccountantId != null) {
      await _linkDao.updateStatus(AccountantLinkStatusValues.linked);
    }
  }

  AccountantLinkInfo _mapRowToInfo(AccountantLinkStateRow? row) {
    if (row == null) {
      return const AccountantLinkInfo();
    }
    return AccountantLinkInfo(
      clientUid: row.clientUid,
      activeAccountantId: row.activeAccountantId,
      accountantName: row.accountantName,
      accountantCrc: row.accountantCrc,
      inviteCode: row.inviteCode,
      consentVersion: row.consentVersion,
      consentAcceptedAt: row.consentAcceptedAt,
      linkedAt: row.linkedAt,
      lastSyncedAt: row.lastSyncedAt,
      status: AccountantLinkStatus.fromValue(row.status),
    );
  }
}
