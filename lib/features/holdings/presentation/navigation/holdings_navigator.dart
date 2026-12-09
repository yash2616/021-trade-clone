import 'package:flutter/widgets.dart';

import 'package:zto_trade_clone/features/market/domain/entity/stock.dart';

/// Where holdings screens send the user. Implemented by the app layer.
abstract interface class HoldingsNavigator {
  /// Opens a sell ticket for a held [stock].
  void openPosition(BuildContext context, Stock stock);
}
