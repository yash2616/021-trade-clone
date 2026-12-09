import 'package:zto_trade_clone/features/trading/domain/entity/order.dart';
import 'package:zto_trade_clone/features/trading/domain/entity/trade_failure.dart';

/// One submission's lifecycle. Exactly one of these holds at a time, so the
/// ticket cannot be busy and filled, or failed and filled, together.
sealed class OrderState {
  const OrderState();
}

final class OrderIdle extends OrderState {
  const OrderIdle();
}

final class OrderSubmitting extends OrderState {
  const OrderSubmitting();
}

final class OrderRejected extends OrderState {
  const OrderRejected(this.failure);
  final TradeFailure failure;
}

final class OrderFilled extends OrderState {
  const OrderFilled(this.receipt);
  final Receipt receipt;
}
