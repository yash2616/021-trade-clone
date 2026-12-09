import 'package:zto_trade_clone/core/services/database/contract/database_service.dart';

/// Tables owned by the watchlist feature. Add a new [Migration] for every
/// change; never edit one that has shipped.
final watchlistMigrations = [
  Migration(1, 'Watchlists with ordered items', (db) async {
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
  }),
];
