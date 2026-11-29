import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'db.g.dart';

/// Last good API response per key (e.g. `children`, `child:ID`), shown when offline.
class CacheEntries extends Table {
  TextColumn get key => text()();
  TextColumn get json => text()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {key};
}

/// Writes made while offline (e.g. a parent marking doses as given), replayed in order.
class PendingMutations extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get method => text()();
  TextColumn get path => text()();
  TextColumn get body => text()();
  /// Child id the mutation affects, so the UI can show "waiting to sync".
  TextColumn get childId => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  IntColumn get attempts => integer().withDefault(const Constant(0))();
  TextColumn get lastError => text().nullable()();
}

@DriftDatabase(tables: [CacheEntries, PendingMutations])
class KhopDb extends _$KhopDb {
  KhopDb([QueryExecutor? executor]) : super(executor ?? driftDatabase(name: 'khop'));

  @override
  int get schemaVersion => 1;

  // ---- cache ----
  Future<void> putCache(String key, Object? data) => into(cacheEntries).insertOnConflictUpdate(
        CacheEntriesCompanion.insert(key: key, json: jsonEncode(data), updatedAt: DateTime.now()),
      );

  Future<(Object?, DateTime)?> getCache(String key) async {
    final row = await (select(cacheEntries)..where((t) => t.key.equals(key))).getSingleOrNull();
    return row == null ? null : (jsonDecode(row.json), row.updatedAt);
  }

  Future<void> clearAll() async {
    await delete(cacheEntries).go();
    await delete(pendingMutations).go();
  }

  // ---- offline queue ----
  Future<int> enqueue({required String method, required String path, required Object body, String? childId}) =>
      into(pendingMutations).insert(PendingMutationsCompanion.insert(
        method: method,
        path: path,
        body: jsonEncode(body),
        childId: Value(childId),
        createdAt: DateTime.now(),
      ));

  Future<List<PendingMutation>> pending() =>
      (select(pendingMutations)..orderBy([(t) => OrderingTerm.asc(t.id)])).get();

  Stream<List<PendingMutation>> watchPending() =>
      (select(pendingMutations)..orderBy([(t) => OrderingTerm.asc(t.id)])).watch();

  Future<void> removeMutation(int id) => (delete(pendingMutations)..where((t) => t.id.equals(id))).go();

  Future<void> markFailed(int id, String error) => (update(pendingMutations)..where((t) => t.id.equals(id))).write(
        PendingMutationsCompanion.custom(
          attempts: pendingMutations.attempts + const Constant(1),
          lastError: Variable(error),
        ),
      );
}
