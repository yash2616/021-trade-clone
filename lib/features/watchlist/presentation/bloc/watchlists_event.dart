import 'package:zto_trade_clone/features/watchlist/domain/entity/watchlist_edit.dart';

sealed class WatchlistsEvent {
  const WatchlistsEvent();
}

final class WatchlistEdited extends WatchlistsEvent {
  const WatchlistEdited(this.edit);
  final WatchlistEdit edit;
}

final class WatchlistSelected extends WatchlistsEvent {
  const WatchlistSelected(this.id);
  final int id;
}
