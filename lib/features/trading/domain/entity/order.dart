import 'package:equatable/equatable.dart';

import 'package:zto_trade_clone/core/domain/money.dart';
import 'package:zto_trade_clone/core/domain/quantity.dart';
import 'package:zto_trade_clone/features/market/domain/entity/stock.dart';

enum Side { buy, sell }

/// A market order filled at [price].
final class Order extends Equatable {
  Order({
    required this.stock,
    required this.side,
    required this.quantity,
    required this.price,
    required this.time,
  }) {
    if (quantity.isZero) {
      throw ArgumentError.value(quantity, 'quantity', 'Must be positive');
    }
  }

  final Stock stock;
  final Side side;
  final Quantity quantity;
  final Money price;
  final DateTime time;

  /// `quantity × price`.
  Money get value => price * quantity;

  @override
  List<Object> get props => [stock, side, quantity, price, time];
}

/// A stored order and the cash balance right after it.
final class Receipt extends Equatable {
  const Receipt({required this.id, required this.order, required this.balance});
  final int id;
  final Order order;
  final Money balance;

  @override
  List<Object> get props => [id, order, balance];
}
