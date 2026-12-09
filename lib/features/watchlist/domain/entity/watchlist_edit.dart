import 'package:zto_trade_clone/features/market/domain/entity/stock.dart';

import 'watchlist_name.dart';

/// A change to the user's watchlists.
sealed class WatchlistEdit {
  const WatchlistEdit();
}

final class CreateWatchlist extends WatchlistEdit {
  const CreateWatchlist(this.name);
  final WatchlistName name;
}

final class RenameWatchlist extends WatchlistEdit {
  const RenameWatchlist(this.id, this.name);
  final int id;
  final WatchlistName name;
}

final class DeleteWatchlist extends WatchlistEdit {
  const DeleteWatchlist(this.id);
  final int id;
}

/// Replaces membership and order in one step, which covers add, remove and
/// reorder.
final class SetWatchlistStocks extends WatchlistEdit {
  const SetWatchlistStocks(this.id, this.stocks);
  final int id;
  final List<Stock> stocks;
}
