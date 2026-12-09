import 'package:zto_trade_clone/features/market/data/models/market_tick.dart';

abstract interface class MarketFeed {
  Stream<MarketTick> get ticks;
  void setActive(bool active);
  void dispose();
}
