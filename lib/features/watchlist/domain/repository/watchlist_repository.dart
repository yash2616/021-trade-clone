import 'package:zto_trade_clone/features/watchlist/domain/entity/watchlist.dart';
import 'package:zto_trade_clone/features/watchlist/domain/entity/watchlist_edit.dart';

abstract interface class WatchlistRepository {
  Future<List<Watchlist>> read();
  Future<List<Watchlist>> apply(Edit edit);
}
