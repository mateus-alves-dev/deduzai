import 'package:drift/drift.dart';

@DataClassName('AccountantLinkStateRow')
class AccountantLinkState extends Table {
  IntColumn get id => integer().withDefault(const Constant(1))();
  TextColumn get clientUid => text().nullable()();
  TextColumn get activeAccountantId => text().nullable()();
  TextColumn get accountantName => text().nullable()();
  TextColumn get accountantCrc => text().nullable()();
  TextColumn get inviteCode => text().nullable()();
  TextColumn get consentVersion => text().nullable()();
  DateTimeColumn get consentAcceptedAt => dateTime().nullable()();
  DateTimeColumn get linkedAt => dateTime().nullable()();
  DateTimeColumn get lastSyncedAt => dateTime().nullable()();
  TextColumn get status => text().withDefault(const Constant('unlinked'))();

  @override
  Set<Column> get primaryKey => {id};
}

abstract final class AccountantLinkStatusValues {
  static const unlinked = 'unlinked';
  static const linking = 'linking';
  static const linked = 'linked';
  static const authExpired = 'auth_expired';
}
