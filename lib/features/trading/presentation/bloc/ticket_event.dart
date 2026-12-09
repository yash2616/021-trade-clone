import 'package:zto_trade_clone/features/trading/domain/entity/order.dart';

sealed class TicketEvent {
  const TicketEvent();
}

/// Starts following the stock's price and the account, so the estimate
/// stays live. Added once, when the bloc is created.
final class TicketSubscriptionRequested extends TicketEvent {
  const TicketSubscriptionRequested();
}

final class TicketSideChanged extends TicketEvent {
  const TicketSideChanged(this.side);
  final Side side;
}

/// The user typed in the quantity field. [input] is the raw text.
final class TicketQuantityChanged extends TicketEvent {
  const TicketQuantityChanged(this.input);
  final String input;
}

/// The + or − button: adds [delta] shares, staying within the limits.
final class TicketQuantityStepped extends TicketEvent {
  const TicketQuantityStepped(this.delta);
  final int delta;
}

/// Max buy, or sell all.
final class TicketMaximumRequested extends TicketEvent {
  const TicketMaximumRequested();
}
