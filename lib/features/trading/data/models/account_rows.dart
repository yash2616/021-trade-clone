import 'package:zto_trade_clone/core/services/database/contract/database_service.dart';
import 'package:zto_trade_clone/features/market/domain/entity/stock.dart';
import 'package:zto_trade_clone/features/trading/domain/entity/holding.dart';
import 'package:zto_trade_clone/features/trading/domain/entity/order.dart';

Holding decodeHolding(DatabaseRow row) => (
  stock: Stock.parse(row['symbol'] as String),
  quantity: row['quantity'] as int,
  cost: row['cost'] as int,
);

DatabaseRow encodeHolding(Holding holding) => {
  'symbol': holding.stock.symbol,
  'quantity': holding.quantity,
  'cost': holding.cost,
};

Receipt decodeReceipt(DatabaseRow row) => (
  id: row['id'] as int,
  balance: row['balance'] as int,
  order: (
    stock: Stock.parse(row['symbol'] as String),
    side: Side.values.byName(row['side'] as String),
    price: row['price'] as int,
    quantity: row['quantity'] as int,
    time: DateTime.fromMillisecondsSinceEpoch(
      row['executed'] as int,
      isUtc: true,
    ),
  ),
);

DatabaseRow encodeOrder(Order order, int balance) => {
  'symbol': order.stock.symbol,
  'quantity': order.quantity,
  'price': order.price,
  'side': order.side.name,
  'executed': order.time.millisecondsSinceEpoch,
  'balance': balance,
};
