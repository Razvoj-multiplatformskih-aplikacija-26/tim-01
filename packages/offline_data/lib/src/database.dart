import 'package:drift/drift.dart';

part 'database.g.dart';

class CachedReviews extends Table {
  TextColumn get scope => text()();
  TextColumn get id => text()();
  TextColumn get serverJson => text().nullable()();
  TextColumn get displayJson => text()();

  @override
  Set<Column<Object>> get primaryKey => {scope, id};
}

class PendingOperations extends Table {
  IntColumn get sequence => integer().autoIncrement()();
  TextColumn get scope => text()();
  TextColumn get operationId => text()();
  TextColumn get kind => text()();
  TextColumn get entityId => text()();
  TextColumn get requestJson => text()();
  TextColumn get optimisticJson => text().nullable()();
  IntColumn get attempts => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get nextAttemptAt => dateTime().nullable()();

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
    {scope, operationId},
    {scope, entityId},
  ];
}

class RejectedOperations extends Table {
  TextColumn get scope => text()();
  TextColumn get operationId => text()();
  TextColumn get entityId => text()();
  TextColumn get kind => text()();
  TextColumn get message => text()();
  TextColumn get originalPayload => text()();
  DateTimeColumn get rejectedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {scope, operationId};
}

class SyncMetadata extends Table {
  TextColumn get scope => text()();
  TextColumn get phase => text().withDefault(const Constant('idle'))();
  TextColumn get message => text().nullable()();
  DateTimeColumn get lastRefresh => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {scope};
}

class ReviewDrafts extends Table {
  TextColumn get scope => text()();
  TextColumn get id => text()();
  TextColumn get payload => text()();

  @override
  Set<Column<Object>> get primaryKey => {scope, id};
}

class CachedFavorites extends Table {
  TextColumn get scope => text()();
  TextColumn get deviceId => text()();
  BoolColumn get selected => boolean()();
  BoolColumn get serverSelected => boolean().withDefault(const Constant(false))();

  @override
  Set<Column<Object>> get primaryKey => {scope, deviceId};
}

/// The app supplies its platform executor. This library imports no dart:io,
/// native bindings, Flutter, or browser-specific API.
@DriftDatabase(
  tables: [CachedReviews, PendingOperations, RejectedOperations, SyncMetadata, ReviewDrafts, CachedFavorites],
)
class OfflineDatabase extends _$OfflineDatabase {
  OfflineDatabase(super.executor);

  @override
  int get schemaVersion => 1;
}
