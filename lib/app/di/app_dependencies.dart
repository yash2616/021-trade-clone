import 'package:zto_trade_clone/core/services/analytics/contract/analytics.dart';
import 'package:zto_trade_clone/core/services/analytics/implementation/analytics_hub.dart';
import 'package:zto_trade_clone/core/services/database/contract/database_service.dart';
import 'package:zto_trade_clone/features/market/data/repository/quote_book_repository.dart';
import 'package:zto_trade_clone/features/market/data/source/local/mock_market_feed.dart';
import 'package:zto_trade_clone/features/market/domain/repository/market_feed_control.dart';
import 'package:zto_trade_clone/features/market/domain/repository/market_repository.dart';
import 'package:zto_trade_clone/features/trading/data/repository/sqlite_account_repository.dart';
import 'package:zto_trade_clone/features/trading/data/source/local/account_local_data_source.dart';
import 'package:zto_trade_clone/features/trading/domain/repository/account_repository.dart';
import 'package:zto_trade_clone/features/trading/domain/repository/demo_account.dart';
import 'package:zto_trade_clone/features/trading/domain/usecase/place_order.dart';
import 'package:zto_trade_clone/features/watchlist/data/repository/sqlite_watchlist_repository.dart';
import 'package:zto_trade_clone/features/watchlist/data/source/local/watchlist_local_data_source.dart';
import 'package:zto_trade_clone/features/watchlist/domain/entity/watchlist.dart';
import 'package:zto_trade_clone/features/watchlist/domain/repository/watchlist_repository.dart';
import 'package:zto_trade_clone/features/watchlist/domain/usecase/edit_watchlist.dart';

/// The composition root: the one place that knows concrete classes.
///
/// Everything is built once here and handed to the widget tree as
/// interfaces. Widgets and blocs never construct repositories or use cases
/// themselves, and tests can build a separate graph per test.
final class AppDependencies {
  AppDependencies._(
    this._database,
    this._feed,
    this._quotes,
    this._account, {
    required this.watchlists,
    required this.initialWatchlists,
    required this.analytics,
  }) : placeOrder = PlaceOrder(_quotes, _account),
       editWatchlist = EditWatchlist(watchlists);

  static Future<AppDependencies> open(
    DatabaseService database, {
    AnalyticsService? analytics,
  }) async {
    try {
      final watchlists = SqliteWatchlistRepository(
        WatchlistLocalDataSource(database),
      );
      final account = await SqliteAccountRepository.load(
        AccountLocalDataSource(database),
      );
      final initial = await watchlists.read();
      final feed = MockMarketFeed();
      final quotes = QuoteBookRepository(feed);
      // Play the opening trades through the same quote book the UI reads.
      feed.simulateOpen();
      return AppDependencies._(
        database,
        feed,
        quotes,
        account,
        watchlists: watchlists,
        initialWatchlists: initial,
        analytics: analytics ?? AnalyticsHub(const []),
      );
    } catch (_) {
      await database.close();
      rethrow;
    }
  }

  final DatabaseService _database;
  final MockMarketFeed _feed;
  final QuoteBookRepository _quotes;
  final SqliteAccountRepository _account;

  final AnalyticsService analytics;
  final WatchlistRepository watchlists;
  final List<Watchlist> initialWatchlists;
  final PlaceOrder placeOrder;
  final EditWatchlist editWatchlist;

  MarketRepository get market => _quotes;
  MarketFeedControl get feedControl => _feed;
  MarketDiagnostics get diagnostics => _quotes;
  AccountRepository get account => _account;
  DemoAccount get demoAccount => _account;

  Future<void> dispose() async {
    _feed.dispose();
    await _quotes.dispose();
    await _account.dispose();
    await _database.close();
  }
}
