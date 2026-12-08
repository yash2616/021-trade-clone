import '../../../core/money.dart';
import '../../market/domain/market.dart';

enum Side { buy, sell }

typedef Holding = ({Stock stock, int quantity, int cost});
typedef Order = ({
  Stock stock,
  Side side,
  int quantity,
  int price,
  DateTime time,
});
typedef Receipt = ({int id, Order order, int balance});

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

// Together with the quote bound, keeps the ten-stock total inside signed int64.
const maxQuantity = 1000000000;
int? parseQuantity(String raw) {
  if (!RegExp(r'^[0-9]+$').hasMatch(raw)) return null;
  final q = int.tryParse(raw);
  return q != null && q > 0 && q <= maxQuantity ? q : null;
}

enum TradeFailure implements Exception {
  quantity('Enter a positive whole number up to 1,00,00,00,000.'),
  funds('Insufficient funds for this order.'),
  shares('You cannot sell more shares than you own.'),
  price('No valid market price. Please retry.'),
  limit('This order exceeds the account limit.'),
  storage('Could not save your order. Please retry.');

  const TradeFailure(this.message);
  final String message;
}

abstract interface class AccountRepository {
  TradingAccount get current;
  Stream<TradingAccount> get changes;
  Future<Receipt> execute(Order order);
  Future<List<Receipt>> history();
}

class PlaceOrder {
  const PlaceOrder(this.market, this.account, {this.now = DateTime.now});
  final MarketRepository market;
  final AccountRepository account;
  final DateTime Function() now;

  Future<Receipt> call(Stock stock, Side side, int quantity) {
    // Capture before the first await or queued database operation.
    final quote = market.latest(stock);
    return account.execute((
      stock: stock,
      side: side,
      quantity: quantity,
      price: quote.price,
      time: now().toUtc(),
    ));
  }
}
