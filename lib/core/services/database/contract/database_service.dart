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

  /// Runs a schema statement. Meant for [Migration]s only.
  Future<void> execute(String sql);
}

abstract interface class DatabaseService implements DatabaseExecutor {
  Future<T> transaction<T>(Future<T> Function(DatabaseExecutor tx) action);
  Future<void> close();
}

/// One versioned schema change, owned by the feature whose tables it
/// touches. The app collects every feature's migrations when it opens the
/// database, so core storage code never names a feature's tables.
final class Migration {
  const Migration(this.version, this.description, this.up);

  /// Database version this step upgrades to. Steps run in version order,
  /// then in list order for the same version.
  final int version;
  final String description;
  final Future<void> Function(DatabaseExecutor db) up;
}

class DatabaseFailure implements Exception {
  const DatabaseFailure(this.cause, {this.uniqueViolation = false});
  final Object cause;

  /// A UNIQUE constraint rejected the change.
  final bool uniqueViolation;

  @override
  String toString() => 'DatabaseFailure($cause)';
}
