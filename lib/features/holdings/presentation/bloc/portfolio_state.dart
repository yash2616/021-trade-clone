import 'package:zto_trade_clone/features/holdings/domain/entity/portfolio_snapshot.dart';
import 'package:zto_trade_clone/features/market/domain/entity/stock.dart';

/// Every holding valued at one consistent set of prices.
///
/// Rows, totals and ranking always come from the same snapshot, so the
/// summary equals the sum of the rows at every moment. A new state is
/// only built when something changed, so states compare by identity;
/// widgets select the row, totals or ranking they show, and those compare
/// by value.
final class PortfolioState {
  const PortfolioState(this.snapshot);
  final PortfolioSnapshot snapshot;

  Map<Stock, Position> get rows => snapshot.rows;
  Totals get totals => snapshot.totals;
  Ranking get ranking => snapshot.ranking;
}
