import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart' as sql;

import '../contract/database_service.dart';

class SqliteDatabaseService extends _Executor implements DatabaseService {
  SqliteDatabaseService._(this._database) : super(_database);
  final sql.Database _database;

  /// Opens or creates the database and brings it up to the newest version
  /// in [migrations]. A database newer than the app is refused rather than
  /// reset, so data is never lost by a downgrade.
  static Future<SqliteDatabaseService> open(
    sql.DatabaseFactory factory, {
    required List<Migration> migrations,
    String? location,
  }) async {
    if (migrations.isEmpty) throw ArgumentError.value(migrations);
    final ordered = [...migrations]
      ..sort((a, b) => a.version.compareTo(b.version));
    Future<void> run(sql.Database db, int from, int to) async {
      for (final step in ordered) {
        if (step.version > from && step.version <= to) {
          await step.up(_Executor(db));
        }
      }
    }

    final file =
        location ?? path.join(await factory.getDatabasesPath(), '021.db');
    return _run(
      () async => SqliteDatabaseService._(
        await factory.openDatabase(
          file,
          options: sql.OpenDatabaseOptions(
            version: ordered.last.version,
            onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
            onCreate: (db, version) => run(db, 0, version),
            onUpgrade: run,
            onDowngrade: (_, from, to) => throw DatabaseFailure(
              StateError('Database version $from is newer than this app ($to)'),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Future<T> transaction<T>(Future<T> Function(DatabaseExecutor tx) action) =>
      _run(() => _database.transaction((tx) => action(_Executor(tx))));

  @override
  Future<void> close() => _database.close();
}

class _Executor implements DatabaseExecutor {
  const _Executor(this._executor);
  final sql.DatabaseExecutor _executor;

  @override
  Future<List<DatabaseRow>> query(String table, {String? orderBy}) =>
      _run(() => _executor.query(table, orderBy: orderBy));

  @override
  Future<int> insert(
    String table,
    DatabaseRow values, {
    bool replace = false,
  }) => _run(
    () => _executor.insert(
      table,
      values,
      conflictAlgorithm: replace ? sql.ConflictAlgorithm.replace : null,
    ),
  );

  @override
  Future<int> update(
    String table,
    DatabaseRow values, {
    String? where,
    List<Object?>? whereArgs,
  }) => _run(
    () => _executor.update(table, values, where: where, whereArgs: whereArgs),
  );

  @override
  Future<int> delete(String table, {String? where, List<Object?>? whereArgs}) =>
      _run(() => _executor.delete(table, where: where, whereArgs: whereArgs));

  @override
  Future<void> execute(String sql) => _run(() => _executor.execute(sql));
}

Future<T> _run<T>(Future<T> Function() action) async {
  try {
    return await action();
  } on sql.DatabaseException catch (error) {
    throw DatabaseFailure(
      error,
      uniqueViolation: error.isUniqueConstraintError(),
    );
  }
}
