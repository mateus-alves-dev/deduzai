import 'dart:async';

import 'package:deduzai/app/flavors.dart';
import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/database/providers/database_providers.dart';
import 'package:deduzai/core/domain/models/category.dart';
import 'package:deduzai/features/accountant_sync/data/accountant_auth_service.dart';
import 'package:deduzai/features/accountant_sync/data/accountant_cloud_gateways.dart';
import 'package:deduzai/features/accountant_sync/data/cloud_fiscal_year_config_service.dart';
import 'package:deduzai/features/accountant_sync/data/firebase_accountant_cloud_gateways.dart';
import 'package:deduzai/features/accountant_sync/data/lazy_firebase_initializer.dart';
import 'package:deduzai/features/accountant_sync/domain/accountant_link_service.dart';
import 'package:deduzai/features/accountant_sync/domain/expense_review_sync_service.dart';
import 'package:deduzai/features/accountant_sync/domain/models/accountant_link_info.dart';
import 'package:deduzai/features/accountant_sync/domain/models/expense_review.dart';
import 'package:deduzai/features/accountant_sync/domain/outbox_sync_engine.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';

/// Current build flavor used only when cloud sync is lazily initialized.
final appFlavorProvider = Provider<AppFlavor>((ref) => AppFlavor.dev);

/// Process-wide lazy Firebase initializer (idle unless user links).
final lazyFirebaseInitializerProvider = Provider<LazyFirebaseInitializer>(
  (ref) => LazyFirebaseInitializer(),
);

final accountantAuthGatewayProvider = Provider<AccountantAuthGateway>(
  (ref) => FirebaseAccountantAuthGateway(
    initializer: ref.watch(lazyFirebaseInitializerProvider),
    flavor: ref.watch(appFlavorProvider),
  ),
);

final accountantFunctionsGatewayProvider = Provider<AccountantFunctionsGateway>(
  (ref) => FirebaseAccountantFunctionsGateway(
    initializer: ref.watch(lazyFirebaseInitializerProvider),
    flavor: ref.watch(appFlavorProvider),
  ),
);

final syncCloudGatewayProvider = Provider<SyncCloudGateway>(
  (ref) => FirebaseSyncCloudGateway(
    initializer: ref.watch(lazyFirebaseInitializerProvider),
    flavor: ref.watch(appFlavorProvider),
  ),
);

final reviewCloudGatewayProvider = Provider<ReviewCloudGateway>(
  (ref) => FirebaseReviewCloudGateway(
    initializer: ref.watch(lazyFirebaseInitializerProvider),
    flavor: ref.watch(appFlavorProvider),
  ),
);

final accountantAuthServiceProvider = Provider<AccountantAuthService>(
  (ref) => AccountantAuthService(
    authGateway: ref.watch(accountantAuthGatewayProvider),
  ),
);

final outboxSyncEngineProvider = Provider<OutboxSyncEngine>((ref) {
  final engine = OutboxSyncEngine(
    ref.watch(databaseProvider),
    ref.watch(syncCloudGatewayProvider),
  );
  ref.onDispose(engine.dispose);
  return engine;
});

final accountantLinkServiceProvider = Provider<AccountantLinkService>(
  (ref) => AccountantLinkService(
    linkDao: ref.watch(accountantLinkDaoProvider),
    outboxDao: ref.watch(syncOutboxDaoProvider),
    reviewDao: ref.watch(expenseReviewDaoProvider),
    functionsGateway: ref.watch(accountantFunctionsGatewayProvider),
    authService: ref.watch(accountantAuthServiceProvider),
    onInitialBackfill: () =>
        ref.read(outboxSyncEngineProvider).enqueueInitialBackfill(),
  ),
);

final expenseReviewSyncServiceProvider = Provider<ExpenseReviewSyncService>((
  ref,
) {
  final service = ExpenseReviewSyncService(
    db: ref.watch(databaseProvider),
    reviewGateway: ref.watch(reviewCloudGatewayProvider),
  );
  ref.onDispose(() => unawaited(service.dispose()));
  return service;
});

final cloudFiscalYearConfigServiceProvider =
    Provider<CloudFiscalYearConfigService>(
      (ref) => CloudFiscalYearConfigService(
        ref.watch(accountantLinkDaoProvider),
        ref.watch(syncCloudGatewayProvider),
      ),
    );

/// Reactive local accountant link state (`unlinked` when absent).
final accountantLinkStateProvider = StreamProvider<AccountantLinkInfo>(
  (ref) => ref.watch(accountantLinkDaoProvider).watchState().map(_mapLinkRow),
);

/// Reactive count of pending / in-flight sync mutations.
final pendingOutboxCountProvider = StreamProvider<int>(
  (ref) => ref.watch(syncOutboxDaoProvider).watchPendingCount(),
);

/// Reactive list of permanently failed outbox mutations (e.g. oversized PDF).
final failedPermanentOutboxProvider = StreamProvider<List<SyncOutboxRow>>(
  (ref) => ref.watch(syncOutboxDaoProvider).watchFailedPermanent(),
);

/// Reactive map of cached accountant expense reviews keyed by `expenseId`.
final expenseReviewMapProvider = StreamProvider<Map<String, ExpenseReview>>(
  (ref) => ref
      .watch(expenseReviewDaoProvider)
      .watchAllMap()
      .map(
        (rows) => {
          for (final entry in rows.entries)
            entry.key: _mapReviewRow(entry.value),
        },
      ),
);

/// Reactive review lookup for a single `expenseId`.
final StreamProviderFamily<ExpenseReview?, String> expenseReviewByIdProvider =
    StreamProvider.family<ExpenseReview?, String>(
      (ref, expenseId) => ref
          .watch(expenseReviewDaoProvider)
          .watchByExpenseId(expenseId)
          .map((row) => row == null ? null : _mapReviewRow(row)),
    );

/// Avoids opening a production Drift database in legacy widget tests that wrap
/// widgets in a [ProviderScope] without overriding [databaseProvider],
/// [accountantLinkDaoProvider], or [accountantLinkStateProvider].
bool shouldWatchAccountantLinkState(BuildContext context) {
  final bindingName = WidgetsBinding.instance.runtimeType.toString();
  final isWidgetTestBinding =
      bindingName.contains('AutomatedTestWidgetsFlutterBinding') ||
      bindingName.contains('LiveTestWidgetsFlutterBinding');
  if (!isWidgetTestBinding) {
    return true;
  }

  var hasProviderScope = false;
  var hasLinkOverride = false;
  final prefixes = [
    accountantLinkStateProvider.toString(),
    accountantLinkDaoProvider.toString(),
    databaseProvider.toString(),
  ];

  context.visitAncestorElements((element) {
    final widget = element.widget;
    if (widget is ProviderScope) {
      hasProviderScope = true;
      for (final override in widget.overrides) {
        final description = override.toString();
        if (prefixes.any(description.startsWith)) {
          hasLinkOverride = true;
          return false;
        }
      }
    }
    return true;
  });

  return !hasProviderScope || hasLinkOverride;
}

AccountantLinkInfo _mapLinkRow(AccountantLinkStateRow? row) {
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

ExpenseReview _mapReviewRow(ExpenseReviewRow row) {
  DeductionCategory? suggestedCategory;
  final rawCategory = row.suggestedCategory;
  if (rawCategory != null) {
    for (final category in DeductionCategory.values) {
      if (category.name == rawCategory) {
        suggestedCategory = category;
        break;
      }
    }
  }
  return ExpenseReview(
    expenseId: row.expenseId,
    accountantId: row.accountantId,
    status: ExpenseReviewStatus.fromValue(row.status),
    reviewedAt: row.reviewedAt,
    note: row.note,
    suggestedCategory: suggestedCategory,
    expenseUpdatedAtAtReview: row.expenseUpdatedAtAtReview,
    localResubmitted: row.localResubmitted,
  );
}
