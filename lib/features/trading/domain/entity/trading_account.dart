import 'package:zto_trade_clone/core/money.dart';
import 'package:zto_trade_clone/features/market/domain/entity/stock.dart';
import 'package:zto_trade_clone/features/trading/domain/entity/holding.dart';
import 'package:zto_trade_clone/features/trading/domain/entity/order.dart';
import 'package:zto_trade_clone/features/trading/domain/entity/trade_failure.dart';
import 'package:zto_trade_clone/features/trading/domain/usecase/parse_quantity.dart';

class TradingAccount {
  static const initialBalance = 100000000;
  const TradingAccount.empty() : balance = initialBalance, holdings = const {};
  TradingAccount(this.balance, Map<Stock, Holding> positions)
    : holdings = Map.unmodifiable(positions);
  final int balance;
  final Map<Stock, Holding> holdings;

  int held(Stock s) => holdings[s]?.quantity ?? 0;

  TradingAccount execute(Order order) {
    final error = validate(order);
    if (error != null) throw error;
    final s = order.stock;
    final buy = order.side == Side.buy;
    final value = order.quantity * order.price;
    final oldCost = holdings[s]?.cost ?? 0;
    final remaining = held(s) + (buy ? order.quantity : -order.quantity);
    final positions = {...holdings};
    if (remaining == 0) {
      positions.remove(s);
    } else {
      final cost = buy
          ? oldCost + value
          : oldCost - roundedRatio(oldCost, order.quantity, held(s));
      positions[s] = (stock: s, quantity: remaining, cost: cost);
    }
    return TradingAccount(balance + (buy ? -value : value), positions);
  }

  TradeFailure? validate(Order order) {
    if (order.quantity < 1 || order.quantity > maxQuantity) {
      return TradeFailure.quantity;
    }
    if (order.price <= 0 || order.price > 100000000) return TradeFailure.price;
    if (order.side == Side.buy) {
      if (order.quantity > balance ~/ order.price) return TradeFailure.funds;
      if (held(order.stock) + order.quantity > maxQuantity) {
        return TradeFailure.limit;
      }
    } else {
      if (order.quantity > held(order.stock)) return TradeFailure.shares;
      if (balance > 9000000000000000000 - order.price * order.quantity) {
        return TradeFailure.limit;
      }
    }
    return null;
  }
}
