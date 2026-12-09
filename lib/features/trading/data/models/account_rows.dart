import 'package:zto_trade_clone/core/domain/money.dart';
import 'package:zto_trade_clone/core/domain/quantity.dart';
import 'package:zto_trade_clone/core/services/database/contract/database_service.dart';
import 'package:zto_trade_clone/features/market/domain/entity/stock.dart';
import 'package:zto_trade_clone/features/trading/domain/entity/holding.dart';
import 'package:zto_trade_clone/features/trading/domain/entity/order.dart';

/// Decoders return `null` for a row they cannot trust (an unknown symbol, a
/// wrong type or a value the domain rejects). The caller skips it, so one
/// damaged row cannot stop the app from opening.
T? _tolerant<T>(T Function() decode) {
  try {
    return decode();
  } on Object {
    return null;
  }
}

Holding? decodeHolding(DatabaseRow row) => _tolerant(
  () => Holding(
    stock: Stock.tryParse(row['symbol'] as String)!,
    quantity: Quantity(row['quantity'] as int),
    cost: Money(row['cost'] as int),
  ),
);

DatabaseRow encodeHolding(Holding holding) => {
  'symbol': holding.stock.symbol,
  'quantity': holding.quantity.shares,
  'cost': holding.cost.paise,
};

Receipt? decodeReceipt(DatabaseRow row) => _tolerant(
  () => Receipt(
    id: row['id'] as int,
    balance: Money(row['balance'] as int),
    order: Order(
      stock: Stock.tryParse(row['symbol'] as String)!,
      side: Side.values.byName(row['side'] as String),
      price: Money(row['price'] as int),
      quantity: Quantity(row['quantity'] as int),
      time: DateTime.fromMillisecondsSinceEpoch(
        row['executed'] as int,
        isUtc: true,
      ),
    ),
  ),
);

DatabaseRow encodeOrder(Order order, Money balance) => {
  'symbol': order.stock.symbol,
  'quantity': order.quantity.shares,
  'price': order.price.paise,
  'side': order.side.name,
  'executed': order.time.millisecondsSinceEpoch,
  'balance': balance.paise,
};
