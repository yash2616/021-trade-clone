import 'package:equatable/equatable.dart';

import 'package:zto_trade_clone/features/market/domain/entity/quote.dart';
import 'package:zto_trade_clone/features/market/domain/entity/stock.dart';
import 'package:zto_trade_clone/features/trading/domain/entity/order.dart';
import 'package:zto_trade_clone/features/trading/domain/usecase/preview_order.dart';

/// The order form and what it would do at the current price.
final class TicketState extends Equatable {
  const TicketState({
    required this.stock,
    required this.side,
    required this.input,
    required this.quote,
    required this.preview,
  });

  final Stock stock;
  final Side side;

  /// Quantity exactly as typed.
  final String input;
  final Quote quote;
  final OrderPreview preview;

  @override
  List<Object> get props => [stock, side, input, quote, preview];
}
