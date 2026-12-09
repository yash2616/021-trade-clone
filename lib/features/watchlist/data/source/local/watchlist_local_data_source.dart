import 'package:zto_trade_clone/core/services/database/contract/database_service.dart';

import '../../../domain/entity/watchlist.dart';
import '../../../domain/entity/watchlist_edit.dart';
import '../../models/watchlist_row.dart';

class WatchlistLocalDataSource {
  const WatchlistLocalDataSource(this.db);
  final DatabaseService db;

  Future<List<Watchlist>> read() => db.transaction(_read);

  Future<List<Watchlist>> _read(DatabaseExecutor tx) async {
    final items = await tx.query('items', orderBy: 'position');
    return [
      for (final row in await tx.query('watchlists', orderBy: 'id'))
        decodeWatchlist(row, items),
    ];
  }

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
