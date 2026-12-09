import 'package:equatable/equatable.dart';

import 'package:zto_trade_clone/features/market/domain/entity/stock.dart';
import 'package:zto_trade_clone/features/trading/domain/entity/holding.dart';

enum SortBy {
  profit('P&L'),
  symbol('Symbol'),
  value('Current value');

  const SortBy(this.label);
  final String label;
}

typedef Position = ({Holding holding, int price, int value, int profit});
typedef Totals = ({int invested, int value, int profit, int balance});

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
