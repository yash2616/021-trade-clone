import 'package:flutter/widgets.dart';

import 'package:zto_trade_clone/features/market/domain/entity/stock.dart';

/// Where market screens send the user. The app layer implements it, so the
/// market feature does not depend on the screens it opens.
abstract interface class MarketNavigator {
  /// Opens the order ticket for [stock].
  void openStock(BuildContext context, Stock stock);
}
