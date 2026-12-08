import 'package:drift/drift.dart';

class MonthlyCheckins extends Table {
  IntColumn get year => integer()();
  IntColumn get month => integer()();
  TextColumn get outcome => text()();
  DateTimeColumn get completedAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {year, month};
}
