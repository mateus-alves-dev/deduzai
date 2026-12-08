import 'dart:async';

import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/database/tables/accountant_link_state_table.dart';
import 'package:deduzai/core/database/tables/expense_reviews_table.dart';
import 'package:deduzai/features/accountant_sync/data/accountant_cloud_gateways.dart';
import 'package:deduzai/features/accountant_sync/domain/models/expense_review.dart';
import 'package:logger/logger.dart';

final _logger = Logger();

/// Synchronizes accountant-authored expense reviews into local `ExpenseReviews`
/// storage while the workspace is actively linked.
///
/// Unlinked workspaces never invoke [ReviewCloudGateway] and keep zero cloud
/// subscriptions open.
class ExpenseReviewSyncService {
  ExpenseReviewSyncService({
    required AppDatabase db,
    required ReviewCloudGateway reviewGateway,
  }) : _db = db,
       _reviewGateway = reviewGateway;

  final AppDatabase _db;
  final ReviewCloudGateway _reviewGateway;

  StreamSubscription<List<ExpenseReview>>? _subscription;
  String? _listeningClientUid;
  int _generation = 0;
  Future<void> _pendingApply = Future<void>.value();

  /// Starts watching `users/{clientUid}/reviews` when linked, or stops any
  /// prior listener without clearing cached reviews when unlinked.
  Future<void> startListening() async {
    final link = await _db.accountantLinkDao.getState();
    if (!_isLinkActive(link)) {
      await _stopListening();
      return;
    }

    final clientUid = link!.clientUid!;
    if (_listeningClientUid == clientUid && _subscription != null) {
      return;
    }

    final generation = await _stopListening();
    if (generation != _generation) return;
    if (_listeningClientUid == clientUid && _subscription != null) {
      return;
    }

    _listeningClientUid = clientUid;
    try {
      _subscription = _reviewGateway
          .watchReviews(clientUid)
          .listen(
            (reviews) => unawaited(
              _enqueueApply(reviews, expectedGeneration: generation),
            ),
            onError: (Object error, StackTrace stackTrace) {
              _logger.w(
                'Error receiving accountant expense reviews for $clientUid',
                error: error,
                stackTrace: stackTrace,
              );
            },
          );
    } on Object catch (error, stackTrace) {
      _listeningClientUid = null;
      _logger.w(
        'Failed to subscribe to accountant expense reviews for $clientUid',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  /// Fetches and applies `users/{clientUid}/reviews` once when linked.
  Future<void> refreshOnce() async {
    final link = await _db.accountantLinkDao.getState();
    if (!_isLinkActive(link)) return;

    final clientUid = link!.clientUid!;
    final generation = _generation;
    try {
      final reviews = await _reviewGateway.fetchReviews(clientUid);
      if (generation != _generation) return;
      await _enqueueApply(reviews, expectedGeneration: generation);
    } on Object catch (error, stackTrace) {
      _logger.w(
        'Failed to refresh accountant expense reviews for $clientUid',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  /// Marks a locally edited `needs_fix` expense as resubmitted until the
  /// accountant emits a newer review or updates its status.
  Future<void> markExpenseEdited(String expenseId) async {
    final existing = await _db.expenseReviewDao.getByExpenseId(expenseId);
    if (existing != null &&
        existing.status == ExpenseReviewStatusValues.needsFix) {
      await _db.expenseReviewDao.markLocalResubmitted(expenseId);
    }
  }

  /// Stops listening and clears cached reviews on accountant unlink without
  /// modifying taxpayer expenses or receipts.
  Future<void> stopAndClearOnUnlink() async {
    await _stopListening();
    await _pendingApply;
    await _db.expenseReviewDao.clearAll();
  }

  /// Cancels any active review stream subscription without clearing cache.
  Future<void> dispose() async {
    await _stopListening();
    await _pendingApply;
  }

  bool _isLinkActive(AccountantLinkStateRow? link) =>
      link != null &&
      link.status == AccountantLinkStatusValues.linked &&
      link.clientUid != null &&
      link.activeAccountantId != null;

  Future<int> _stopListening() async {
    final generation = ++_generation;
    _listeningClientUid = null;
    final cancelFuture = _subscription?.cancel();
    _subscription = null;
    await cancelFuture;
    return generation;
  }

  Future<void> _enqueueApply(
    List<ExpenseReview> reviews, {
    required int expectedGeneration,
  }) {
    final previous = _pendingApply;
    final next = () async {
      await previous;
      if (expectedGeneration != _generation) return;
      try {
        await _applyIncomingReviews(reviews);
      } on Object catch (error, stackTrace) {
        _logger.w(
          'Failed to apply incoming accountant expense reviews',
          error: error,
          stackTrace: stackTrace,
        );
      }
    }();
    _pendingApply = next;
    return next;
  }

  Future<void> _applyIncomingReviews(List<ExpenseReview> reviews) async {
    final activeIds = reviews.map((review) => review.expenseId).toSet();

    await _db.transaction(() async {
      final expensesById = <String, Expense>{};
      if (activeIds.isNotEmpty) {
        final expenseRows = await (_db.select(
          _db.expenses,
        )..where((expense) => expense.id.isIn(activeIds))).get();
        for (final expense in expenseRows) {
          expensesById[expense.id] = expense;
        }
      }

      for (final review in reviews) {
        final existing = await _db.expenseReviewDao.getByExpenseId(
          review.expenseId,
        );
        final keepResubmitted =
            existing != null &&
            existing.localResubmitted &&
            existing.status == ExpenseReviewStatusValues.needsFix &&
            review.status == ExpenseReviewStatus.needsFix &&
            !_isReviewedAtStrictlyNewer(review.reviewedAt, existing.reviewedAt);
        final localExpense = expensesById[review.expenseId];

        await _db.expenseReviewDao.upsertReview(
          expenseId: review.expenseId,
          accountantId: review.accountantId,
          status: review.status.value,
          note: review.note,
          suggestedCategory: review.suggestedCategory?.name,
          reviewedAt: review.reviewedAt,
          expenseUpdatedAtAtReview: localExpense?.updatedAt,
          localResubmitted: keepResubmitted,
        );
      }

      await _db.expenseReviewDao.deleteNotIn(activeIds);
    });
  }

  // Drift persists DateTime as Unix seconds, so comparing at second granularity
  // prevents re-emitted Firestore timestamps with sub-second milliseconds from
  // falsely resetting localResubmitted.
  bool _isReviewedAtStrictlyNewer(DateTime incoming, DateTime existing) {
    final incomingSeconds = (incoming.millisecondsSinceEpoch / 1000).floor();
    final existingSeconds = (existing.millisecondsSinceEpoch / 1000).floor();
    return incomingSeconds > existingSeconds;
  }
}
