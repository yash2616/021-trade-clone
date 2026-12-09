import 'package:equatable/equatable.dart';

import 'package:zto_trade_clone/core/domain/money.dart';
import 'package:zto_trade_clone/core/domain/quantity.dart';
import 'package:zto_trade_clone/features/market/domain/entity/stock.dart';
import 'package:zto_trade_clone/features/trading/domain/entity/holding.dart';
import 'package:zto_trade_clone/features/trading/domain/entity/order.dart';
import 'package:zto_trade_clone/features/trading/domain/entity/trade_failure.dart';

/// Cash and holdings. Immutable: [execute] returns the next account.
final class TradingAccount extends Equatable {
  static const initialBalance = Money(100000000);

  /// Prices above this are rejected, which keeps every total inside int64.
  static const maximumPrice = Money(100000000);
  static const _maximumBalance = Money(9000000000000000000);

  const TradingAccount.empty() : balance = initialBalance, holdings = const {};
  TradingAccount(this.balance, Map<Stock, Holding> positions)
    : holdings = Map.unmodifiable(positions);

  final Money balance;
  final Map<Stock, Holding> holdings;

  Quantity held(Stock s) => holdings[s]?.quantity ?? Quantity.zero;

  TradingAccount execute(Order order) {
    final error = validate(order);
    if (error != null) throw error;
    final s = order.stock;
    final buy = order.side == Side.buy;
    final value = order.value;
    final owned = held(s);
    final oldCost = holdings[s]?.cost ?? Money.zero;
    final remaining = buy ? owned + order.quantity : owned - order.quantity;
    final positions = {...holdings};
    if (remaining.isZero) {
      positions.remove(s);
    } else {
      final cost = buy
          ? oldCost + value
          : oldCost - oldCost.proportion(order.quantity.shares, owned.shares);
      positions[s] = Holding(stock: s, quantity: remaining, cost: cost);
    }
    return TradingAccount(buy ? balance - value : balance + value, positions);
  }

  TradeFailure? validate(Order order) =>
      check(order.stock, order.side, order.quantity, order.price);

  /// Why an order of [quantity] [stock] at [price] would be rejected, or
  /// `null` if this account can fill it.
  TradeFailure? check(Stock stock, Side side, Quantity quantity, Money price) {
    if (!price.isPositive || price > maximumPrice) return TradeFailure.price;
    if (quantity.isZero) return TradeFailure.quantity;
    if (side == Side.buy) {
      if (quantity.shares > balance.countOf(price)) return TradeFailure.funds;
      if (held(stock).shares + quantity.shares > Quantity.maximum) {
        return TradeFailure.limit;
      }
    } else {
      if (quantity > held(stock)) return TradeFailure.shares;
      if (balance > _maximumBalance - price * quantity) {
        return TradeFailure.limit;
      }
    }
    return null;
  }

  /// The most shares of [stock] this account can buy at [price], or sell.
  Quantity maximumFor(Stock stock, Side side, Money price) => switch (side) {
    Side.buy => Quantity(
      balance.countOf(price).clamp(0, Quantity.maximum - held(stock).shares),
    ),
    Side.sell => held(stock),
  };

  @override
  List<Object> get props => [balance, holdings];
}
