import 'package:equatable/equatable.dart';

import 'package:zto_trade_clone/core/domain/money.dart';
import 'package:zto_trade_clone/core/domain/quantity.dart';
import 'package:zto_trade_clone/features/market/domain/entity/stock.dart';
import 'package:zto_trade_clone/features/trading/domain/entity/order.dart';
import 'package:zto_trade_clone/features/trading/domain/entity/trade_failure.dart';
import 'package:zto_trade_clone/features/trading/domain/entity/trading_account.dart';

/// What an order would do if it filled at the current price. The ticket
/// shows it live; [PlaceOrder] still re-checks at the moment of fill.
final class OrderPreview extends Equatable {
  const OrderPreview({
    required this.side,
    required this.quantity,
    required this.held,
    required this.balance,
    required this.value,
    required this.cashAfter,
    required this.maximum,
    required this.failure,
  });

  final Side side;

  /// `null` when the typed quantity is not a positive whole number.
  final Quantity? quantity;
  final Quantity held;
  final Money balance;

  /// Estimated cost (buy) or proceeds (sell).
  final Money value;
  final Money cashAfter;

  /// Most shares that can be bought with the cash, or sold.
  final Quantity maximum;
  final TradeFailure? failure;

  bool get canSubmit => failure == null;

  /// Cash still needed for a buy that cannot be afforded.
  Money get shortfall => value - balance;

  @override
  List<Object?> get props => [
    side,
    quantity,
    held,
    balance,
    value,
    cashAfter,
    maximum,
    failure,
  ];
}

OrderPreview previewOrder({
  required TradingAccount account,
  required Stock stock,
  required Side side,
  required Quantity? quantity,
  required Money price,
}) {
  final value = quantity == null ? Money.zero : price * quantity;
  return OrderPreview(
    side: side,
    quantity: quantity,
    held: account.held(stock),
    balance: account.balance,
    value: value,
    cashAfter: side == Side.buy
        ? account.balance - value
        : account.balance + value,
    maximum: account.maximumFor(stock, side, price),
    failure: quantity == null
        ? TradeFailure.quantity
        : account.check(stock, side, quantity, price),
  );
}
