import 'package:drift/drift.dart';

@DataClassName('ExpenseReviewRow')
class ExpenseReviews extends Table {
  TextColumn get expenseId => text()();
  TextColumn get accountantId => text()();
  TextColumn get status => text()();
  TextColumn get note => text().nullable()();
  TextColumn get suggestedCategory => text().nullable()();
  DateTimeColumn get reviewedAt => dateTime()();
  DateTimeColumn get expenseUpdatedAtAtReview => dateTime().nullable()();
  BoolColumn get localResubmitted =>
      boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {expenseId};
}

abstract final class ExpenseReviewStatusValues {
  static const pending = 'pending';
  static const approved = 'approved';
  static const needsFix = 'needs_fix';
}
