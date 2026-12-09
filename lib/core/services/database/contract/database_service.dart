typedef DatabaseRow = Map<String, Object?>;

abstract interface class DatabaseExecutor {
  Future<List<DatabaseRow>> query(String table, {String? orderBy});
  Future<int> insert(String table, DatabaseRow values, {bool replace = false});
  Future<int> update(
    String table,
    DatabaseRow values, {
    String? where,
    List<Object?>? whereArgs,
  });
  Future<int> delete(String table, {String? where, List<Object?>? whereArgs});
}

abstract interface class DatabaseService implements DatabaseExecutor {
  Future<T> transaction<T>(Future<T> Function(DatabaseExecutor tx) action);
  Future<void> close();
}

class DatabaseFailure implements Exception {
  const DatabaseFailure(this.cause);
  final Object cause;
}
