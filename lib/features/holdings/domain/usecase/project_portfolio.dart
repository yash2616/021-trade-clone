import 'package:zto_trade_clone/core/domain/money.dart';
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
  var cost = Money.zero, value = Money.zero;
  for (final h in account.holdings.values) {
    final price = market[h.stock]!.price;
    final old = previous?.rows[h.stock];
    // Reuse unchanged rows so their widgets can skip rebuilding.
    final row = old != null && old.holding == h && old.price == price
        ? old
        : Position(h, price);
    rows[h.stock] = row;
    cost += h.cost;
    value += row.value;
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
  return PortfolioSnapshot(
    Map.unmodifiable(rows),
    Totals(invested: cost, value: value, balance: account.balance),
    Ranking(keys, sort, descending),
  );
}
