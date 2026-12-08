import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as path;

import '../features/trading/domain/trading.dart';

Future<Database> openStore(DatabaseFactory factory, {String? location}) async {
  final file =
      location ?? path.join(await factory.getDatabasesPath(), '021.db');
  return factory.openDatabase(
    file,
    options: OpenDatabaseOptions(
      version: 1,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (db, _) async {
        await db.execute(
          'CREATE TABLE wallet (id INTEGER PRIMARY KEY CHECK(id=1), balance INTEGER NOT NULL CHECK(balance>=0))',
        );
        await db.insert('wallet', {
          'id': 1,
          'balance': TradingAccount.initialBalance,
        });
        await db.execute(
          'CREATE TABLE holdings (symbol TEXT PRIMARY KEY, quantity INTEGER NOT NULL CHECK(quantity>0), cost INTEGER NOT NULL CHECK(cost>0))',
        );
        await db.execute(
          '''CREATE TABLE orders (id INTEGER PRIMARY KEY AUTOINCREMENT, symbol TEXT NOT NULL,
        side TEXT NOT NULL, quantity INTEGER NOT NULL, price INTEGER NOT NULL, executed INTEGER NOT NULL, balance INTEGER NOT NULL)''',
        );
        await db.execute(
          'CREATE TABLE watchlists (id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT UNIQUE NOT NULL COLLATE NOCASE)',
        );
        await db.execute(
          '''CREATE TABLE items (list_id INTEGER REFERENCES watchlists(id) ON DELETE CASCADE,
        symbol TEXT NOT NULL, position INTEGER NOT NULL, PRIMARY KEY(list_id,symbol), UNIQUE(list_id,position))''',
        );
        await db.insert('watchlists', {'name': 'Favourites'});
        await db.execute(
          "INSERT INTO items VALUES (1,'RELIANCE',0),(1,'TCS',1),(1,'INFY',2),(1,'HDFCBANK',3)",
        );
      },
    ),
  );
}
