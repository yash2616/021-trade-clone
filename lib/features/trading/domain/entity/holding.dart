import 'package:equatable/equatable.dart';

import 'package:zto_trade_clone/core/domain/money.dart';
import 'package:zto_trade_clone/core/domain/quantity.dart';
import 'package:zto_trade_clone/features/market/domain/entity/stock.dart';

/// Shares of one stock and what they cost in total.
///
/// The total cost is kept, not the average, so partial sells can release
/// cost exactly and the average is only rounded for display.
final class Holding extends Equatable {
  Holding({required this.stock, required this.quantity, required this.cost}) {
    if (quantity.isZero) {
      throw ArgumentError.value(quantity, 'quantity', 'Must be positive');
    }
    if (!cost.isPositive) {
      throw ArgumentError.value(cost, 'cost', 'Must be positive');
    }
  }

  final Stock stock;
  final Quantity quantity;
  final Money cost;

  /// Average price per share, rounded half up to the paisa.
  Money get averagePrice => cost.proportion(1, quantity.shares);

  @override
  List<Object> get props => [stock, quantity, cost];
}
