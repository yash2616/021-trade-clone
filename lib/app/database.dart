import 'package:sqflite/sqflite.dart';

import 'package:zto_trade_clone/core/services/database/contract/database_service.dart';
import 'package:zto_trade_clone/core/services/database/implementation/sqlite_database_service.dart';
import 'package:zto_trade_clone/features/trading/data/source/local/account_schema.dart';
import 'package:zto_trade_clone/features/watchlist/data/source/local/watchlist_schema.dart';

/// Every feature's migrations, in the order they were introduced.
final appMigrations = [...accountMigrations, ...watchlistMigrations];

/// Opens the app database with every feature's tables.
Future<DatabaseService> openAppDatabase(
  DatabaseFactory factory, {
  String? location,
}) => SqliteDatabaseService.open(
  factory,
  migrations: appMigrations,
  location: location,
);
