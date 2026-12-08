import 'package:equatable/equatable.dart';

import '../../market/domain/market.dart';
import '../../trading/domain/trading.dart';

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
  PortfolioSnapshot._(this.rows, this.totals, this.ranking);
  final Map<Stock, Position> rows;
  final Totals totals;
  final Ranking ranking;

  factory PortfolioSnapshot.project(
    TradingAccount account,
    MarketSnapshot market, {
    SortBy sort = SortBy.profit,
    bool descending = true,
    PortfolioSnapshot? previous,
  }) {
    final rows = <Stock, Position>{};
    var cost = 0, value = 0;
    for (final h in account.holdings.values) {
      final price = market[h.stock]!.price;
      final old = previous?.rows[h.stock];
      final current = h.quantity * price;
      rows[h.stock] = old != null && old.holding == h && old.price == price
          ? old
          : (
              holding: h,
              price: price,
              value: current,
              profit: current - h.cost,
            );
      cost += h.cost;
      value += current;
    }
    final keys = rows.keys.toList()
      ..sort((a, b) {
        final diff = switch (sort) {
          SortBy.profit => rows[a]!.profit.compareTo(rows[b]!.profit),
          SortBy.value => rows[a]!.value.compareTo(rows[b]!.value),
          SortBy.symbol => a.symbol.compareTo(b.symbol),
        };
        return diff == 0
            ? a.symbol.compareTo(b.symbol)
            : descending
            ? -diff
            : diff;
      });
    return PortfolioSnapshot._(Map.unmodifiable(rows), (
      invested: cost,
      value: value,
      profit: value - cost,
      balance: account.balance,
    ), Ranking(keys, sort, descending));
  }
}
