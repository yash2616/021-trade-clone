import 'package:zto_trade_clone/core/domain/quantity.dart';
import 'package:zto_trade_clone/features/market/domain/entity/stock.dart';
import 'package:zto_trade_clone/features/trading/domain/entity/order.dart';

sealed class OrderEvent {
  const OrderEvent();
}

final class SubmitOrder extends OrderEvent {
  const SubmitOrder(this.stock, this.side, this.quantity);
  final Stock stock;
  final Side side;
  final Quantity quantity;
}

/// The user changed the ticket, so a previous rejection no longer applies.
final class DismissOrderFailure extends OrderEvent {
  const DismissOrderFailure();
}
