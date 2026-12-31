import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

class ProfileRows extends Table {
  TextColumn get userId => text()();
  TextColumn get displayName => text()();
  TextColumn get phone => text()();
  TextColumn get language => text().withDefault(const Constant('en'))();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{userId};
}

class BusinessRows extends Table {
  TextColumn get id => text()();
  TextColumn get userId => text()();
  TextColumn get name => text()();
  TextColumn get tagline => text().withDefault(const Constant(''))();
  TextColumn get phone => text().withDefault(const Constant(''))();
  TextColumn get address => text().withDefault(const Constant(''))();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

class ConsentRows extends Table {
  TextColumn get id => text()();
  TextColumn get userId => text()();
  TextColumn get policyVersion => text()();
  TextColumn get purpose => text()();
  DateTimeColumn get grantedAt => dateTime()();
  DateTimeColumn get withdrawnAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

class DesignRows extends Table {
  TextColumn get id => text()();
  TextColumn get userId => text()();
  TextColumn get title => text()();
  TextColumn get templateId => text()();
  IntColumn get templateVersion => integer()();
  IntColumn get revision => integer().withDefault(const Constant(1))();
  TextColumn get bindingsJson => text()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

@DriftDatabase(
  tables: <Type>[ProfileRows, BusinessRows, ConsentRows, DesignRows],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  @override
  int get schemaVersion => 1;

  static QueryExecutor _openConnection() {
    return driftDatabase(name: 'postermint_local');
  }

  /// Strictly removes all user-scoped local rows on logout or account switch (`S-11`).
  Future<void> wipeAllUserData() async {
    await transaction(() async {
      await delete(designRows).go();
      await delete(consentRows).go();
      await delete(businessRows).go();
      await delete(profileRows).go();
    });
  }
}
