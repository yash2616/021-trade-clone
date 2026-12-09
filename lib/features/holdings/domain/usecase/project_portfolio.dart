import 'package:zto_trade_clone/features/holdings/domain/entity/portfolio_snapshot.dart';
import 'package:zto_trade_clone/features/market/domain/entity/quote.dart';
import 'package:zto_trade_clone/features/market/domain/entity/stock.dart';
import 'package:zto_trade_clone/features/trading/domain/entity/trading_account.dart';

PortfolioSnapshot projectPortfolio(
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
        : (holding: h, price: price, value: current, profit: current - h.cost);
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
  return PortfolioSnapshot(Map.unmodifiable(rows), (
    invested: cost,
    value: value,
    profit: value - cost,
    balance: account.balance,
  ), Ranking(keys, sort, descending));
}
