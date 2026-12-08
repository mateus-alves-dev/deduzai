import 'package:deduzai/core/database/app_database.dart';
import 'package:deduzai/core/database/tables/expense_reviews_table.dart';
import 'package:drift/drift.dart';

part 'expense_review_dao.g.dart';

@DriftAccessor(tables: [ExpenseReviews])
class ExpenseReviewDao extends DatabaseAccessor<AppDatabase>
    with _$ExpenseReviewDaoMixin {
  ExpenseReviewDao(super.attachedDatabase);

  Future<void> upsertReview({
    required String expenseId,
    required String accountantId,
    required String status,
    required DateTime reviewedAt,
    String? note,
    String? suggestedCategory,
    DateTime? expenseUpdatedAtAtReview,
    bool? localResubmitted,
  }) =>
      into(expenseReviews).insertOnConflictUpdate(
        ExpenseReviewsCompanion.insert(
          expenseId: expenseId,
          accountantId: accountantId,
          status: status,
          note: Value(note),
          suggestedCategory: Value(suggestedCategory),
          reviewedAt: reviewedAt,
          expenseUpdatedAtAtReview: Value(expenseUpdatedAtAtReview),
          localResubmitted: Value(localResubmitted ?? false),
        ),
      );

  Future<void> markLocalResubmitted(String expenseId) =>
      (update(expenseReviews)..where((r) => r.expenseId.equals(expenseId)))
          .write(
            const ExpenseReviewsCompanion(localResubmitted: Value(true)),
          );

  Future<ExpenseReviewRow?> getByExpenseId(String expenseId) =>
      (select(expenseReviews)..where((r) => r.expenseId.equals(expenseId)))
          .getSingleOrNull();

  Stream<ExpenseReviewRow?> watchByExpenseId(String expenseId) =>
      (select(expenseReviews)..where((r) => r.expenseId.equals(expenseId)))
          .watchSingleOrNull();

  Stream<Map<String, ExpenseReviewRow>> watchAllMap() =>
      select(expenseReviews).watch().map(
        (rows) => {for (final row in rows) row.expenseId: row},
      );

  Future<void> deleteNotIn(Set<String> activeExpenseIds) {
    if (activeExpenseIds.isEmpty) {
      return clearAll();
    }
    return (delete(expenseReviews)
          ..where((r) => r.expenseId.isNotIn(activeExpenseIds)))
        .go();
  }

  Future<void> clearAll() => delete(expenseReviews).go();
}
