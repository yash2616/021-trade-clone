import 'package:zto_trade_clone/core/domain/result.dart';
import 'package:zto_trade_clone/features/watchlist/domain/entity/watchlist.dart';
import 'package:zto_trade_clone/features/watchlist/domain/entity/watchlist_edit.dart';
import 'package:zto_trade_clone/features/watchlist/domain/entity/watchlist_failure.dart';

abstract interface class WatchlistRepository {
  Future<List<Watchlist>> read();

  /// Saves [edit] and returns every list as stored afterwards.
  Future<Result<List<Watchlist>, WatchlistFailure>> apply(WatchlistEdit edit);
}
