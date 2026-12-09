import 'package:equatable/equatable.dart';

import 'package:zto_trade_clone/core/domain/money.dart';
import 'package:zto_trade_clone/features/market/domain/entity/stock.dart';
import 'package:zto_trade_clone/features/trading/domain/entity/holding.dart';

enum SortBy {
  profit('P&L'),
  symbol('Symbol'),
  value('Current value');

  const SortBy(this.label);
  final String label;
}

/// One holding valued at one price.
final class Position extends Equatable {
  Position(this.holding, this.price)
    : value = price * holding.quantity,
      profit = price * holding.quantity - holding.cost;

  final Holding holding;
  final Money price;
  final Money value;
  final Money profit;

  @override
  List<Object> get props => [holding, price];
}

/// Sums of every [Position] in the same snapshot, plus cash.
final class Totals extends Equatable {
  const Totals({
    required this.invested,
    required this.value,
    required this.balance,
  });
  final Money invested;
  final Money value;
  final Money balance;
  Money get profit => value - invested;

  @override
  List<Object> get props => [invested, value, balance];
}

class Ranking extends Equatable {
  Ranking(List<Stock> symbols, this.sort, this.descending)
    : symbols = List.unmodifiable(symbols);
  final List<Stock> symbols;
  final SortBy sort;
  final bool descending;
  @override
  List<Object> get props => [symbols, sort, descending];
}

class PortfolioSnapshot {
  PortfolioSnapshot(this.rows, this.totals, this.ranking);
  final Map<Stock, Position> rows;
  final Totals totals;
  final Ranking ranking;
}
