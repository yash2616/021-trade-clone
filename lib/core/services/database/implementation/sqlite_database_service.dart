import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart' as sql;

import '../contract/database_service.dart';
import 'schema.dart';

class SqliteDatabaseService extends _Executor implements DatabaseService {
  SqliteDatabaseService._(this._database) : super(_database);
  final sql.Database _database;

  static Future<SqliteDatabaseService> open(
    sql.DatabaseFactory factory, {
    String? location,
  }) async {
    final file =
        location ?? path.join(await factory.getDatabasesPath(), '021.db');
    return SqliteDatabaseService._(
      await factory.openDatabase(file, options: schema),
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
}

Future<T> _run<T>(Future<T> Function() action) async {
  try {
    return await action();
  } on sql.DatabaseException catch (error) {
    throw DatabaseFailure(error);
  }
}
