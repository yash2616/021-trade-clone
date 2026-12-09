import 'package:equatable/equatable.dart';

import 'package:zto_trade_clone/features/market/domain/entity/stock.dart';

import 'watchlist_name.dart';

/// A named, ordered list of stocks. A stock appears at most once.
final class Watchlist extends Equatable {
  Watchlist({required this.id, required this.name, required List<Stock> stocks})
    // A set literal keeps the first position of any repeated stock.
    : stocks = List.unmodifiable({...stocks});

  final int id;
  final WatchlistName name;
  final List<Stock> stocks;

  Watchlist copyWith({WatchlistName? name, List<Stock>? stocks}) =>
      Watchlist(id: id, name: name ?? this.name, stocks: stocks ?? this.stocks);

  @override
  List<Object> get props => [id, name, stocks];
}
