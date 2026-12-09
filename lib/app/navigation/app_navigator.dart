import 'package:flutter/widgets.dart';

import 'package:zto_trade_clone/features/holdings/presentation/navigation/holdings_navigator.dart';
import 'package:zto_trade_clone/features/market/domain/entity/stock.dart';
import 'package:zto_trade_clone/features/market/presentation/navigation/market_navigator.dart';
import 'package:zto_trade_clone/features/trading/domain/entity/order.dart';
import 'package:zto_trade_clone/features/trading/presentation/screen/ticket_page.dart';

/// Connects the features' navigation needs to the screens that meet them.
/// Features only see their own navigator interface.
final class AppNavigator implements MarketNavigator, HoldingsNavigator {
  const AppNavigator();

  @override
  void openStock(BuildContext context, Stock stock) =>
      openTicket(context, stock);

  @override
  void openPosition(BuildContext context, Stock stock) =>
      openTicket(context, stock, side: Side.sell);
}
