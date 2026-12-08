import 'package:sqflite/sqflite.dart';

import '../../market/domain/market.dart';
import '../domain/watchlist.dart';

class SqlLists implements WatchlistRepository {
  SqlLists(this.db);
  final Database db;

  @override
  Future<List<Watchlist>> read() => db.transaction(_read);

  Future<List<Watchlist>> _read(DatabaseExecutor tx) async {
    final items = await tx.query('items', orderBy: 'position');
    return [
      for (final row in await tx.query('watchlists', orderBy: 'id'))
        (
          id: row['id'] as int,
          name: row['name'] as String,
          stocks: List<Stock>.unmodifiable(
            items
                .where((i) => i['list_id'] == row['id'])
                .map((i) => Stock.parse(i['symbol'] as String)),
          ),
        ),
    ];
  }

  @override
  Future<List<Watchlist>> apply(Edit edit) => db.transaction((tx) async {
    final id = edit.id;
    switch (edit) {
      case NameList(:final name):
        if (id == 0) {
          await tx.insert('watchlists', {'name': name.trim()});
        } else {
          await tx.update(
            'watchlists',
            {'name': name.trim()},
            where: 'id=?',
            whereArgs: [id],
          );
        }
      case DeleteList():
        await tx.delete('watchlists', where: 'id=?', whereArgs: [id]);
      case SetStocks(:final stocks):
        await tx.delete('items', where: 'list_id=?', whereArgs: [id]);
        for (final (i, s) in stocks.indexed) {
          await tx.insert('items', {
            'list_id': id,
            'symbol': s.symbol,
            'position': i,
          });
        }
    }
    return _read(tx);
  });
}
