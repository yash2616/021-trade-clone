import 'package:zto_trade_clone/features/watchlist/domain/entity/watchlist_edit.dart';

sealed class WatchlistsEvent {
  const WatchlistsEvent();
}

class EditList extends WatchlistsEvent {
  const EditList(this.edit);
  final Edit edit;
}

class SelectList extends WatchlistsEvent {
  const SelectList(this.id);
  final int id;
}
