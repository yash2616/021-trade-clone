import 'package:zto_trade_clone/core/services/analytics/contract/analytics.dart';
import 'package:zto_trade_clone/core/services/analytics/implementation/analytics_hub.dart';
import 'package:zto_trade_clone/core/services/database/contract/database_service.dart';
import 'package:zto_trade_clone/features/market/data/repository/quote_repository.dart';
import 'package:zto_trade_clone/features/market/data/source/local/mock_market_feed.dart';
import 'package:zto_trade_clone/features/trading/data/repository/sql_account_repository.dart';
import 'package:zto_trade_clone/features/trading/data/source/local/account_local_data_source.dart';
import 'package:zto_trade_clone/features/watchlist/data/repository/sql_watchlist_repository.dart';
import 'package:zto_trade_clone/features/watchlist/data/source/local/watchlist_local_data_source.dart';
import 'package:zto_trade_clone/features/watchlist/domain/entity/watchlist.dart';

class Session {
  Session._(
    this.db,
    this.account,
    this.lists,
    this.initial,
    this.feed,
    this.analytics,
  ) : quotes = Quotes(feed) {
    feed.simulateOpen();
  }
  final DatabaseService db;
  final AnalyticsService analytics;
  final SqlAccount account;
  final SqlLists lists;
  final List<Watchlist> initial;
  final MockMarketFeed feed;
  final Quotes quotes;

  static Future<Session> open(
    DatabaseService db, {
    AnalyticsService? analytics,
  }) async {
    try {
      final lists = SqlLists(WatchlistLocalDataSource(db));
      return Session._(
        db,
        await SqlAccount.load(AccountLocalDataSource(db)),
        lists,
        await lists.read(),
        MockMarketFeed(),
        analytics ?? AnalyticsHub(const []),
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
