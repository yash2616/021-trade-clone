import '../../market/domain/market.dart';

typedef Watchlist = ({int id, String name, List<Stock> stocks});

sealed class ListEvent {
  const ListEvent();
}

sealed class Edit extends ListEvent {
  const Edit(this.id);
  final int id;
}

class NameList extends Edit {
  const NameList(super.id, this.name);
  final String name;
}

class DeleteList extends Edit {
  const DeleteList(super.id);
}

class SetStocks extends Edit {
  const SetStocks(super.id, this.stocks);
  final List<Stock> stocks;
}

abstract interface class WatchlistRepository {
  Future<List<Watchlist>> read();
  Future<List<Watchlist>> apply(Edit edit);
}

class SelectList extends ListEvent {
  const SelectList(this.id);
  final int id;
}
