import 'package:equatable/equatable.dart';

import 'package:zto_trade_clone/core/domain/money.dart';
import 'package:zto_trade_clone/features/market/domain/entity/stock.dart';

/// The latest traded price of one stock.
final class Quote extends Equatable {
  Quote({
    required this.stock,
    required this.price,
    required this.previous,
    required this.sequence,
    required this.time,
  }) {
    if (!price.isPositive || !previous.isPositive) {
      throw ArgumentError.value(price, 'price', 'Must be positive');
    }
  }

  /// The opening quote, at the previous close.
  Quote.opening(this.stock, this.time)
    : price = stock.close,
      previous = stock.close,
      sequence = 0;

  final Stock stock;
  final Money price;

  /// The price of the tick before this one. Drives the up/down flash.
  final Money previous;

  /// Position of this tick in the whole market stream.
  final int sequence;
  final DateTime time;

  /// Change since the previous close.
  Money get change => price - stock.close;

  /// -1, 0 or 1 for the move from the previous tick.
  int get tick => (price - previous).sign;

  @override
  List<Object> get props => [stock, price, previous, sequence, time];
}

typedef MarketSnapshot = Map<Stock, Quote>;
