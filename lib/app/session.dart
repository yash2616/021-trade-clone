import 'package:sqflite/sqflite.dart';

import '../core/database.dart';
import '../features/market/data/quotes.dart';
import '../features/trading/data/sql_account.dart';
import '../features/watchlist/data/sql_lists.dart';
import '../features/watchlist/domain/watchlist.dart';

class Session {
  Session._(this.db, this.account, this.lists, this.initial, this.feed)
    : quotes = Quotes(feed);
  final Database db;
  final SqlAccount account;
  final SqlLists lists;
  final List<Watchlist> initial;
  final MockMarketFeed feed;
  final Quotes quotes;

  static Future<Session> open(
    DatabaseFactory factory, {
    String? location,
  }) async {
    final db = await openStore(factory, location: location);
    try {
      final lists = SqlLists(db);
      return Session._(
        db,
        await SqlAccount.load(db),
        lists,
        await lists.read(),
        MockMarketFeed(),
      );
    } catch (_) {
      await db.close();
      rethrow;
    }
  }

  Future<void> dispose() async {
    feed.dispose();
    await quotes.dispose();
    await account.dispose();
    await db.close();
  }
}
