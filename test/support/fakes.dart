import 'dart:async';

import 'package:zto_trade_clone/core/domain/money.dart';
import 'package:zto_trade_clone/features/market/data/models/market_tick.dart';
import 'package:zto_trade_clone/features/market/data/source/market_feed.dart';
import 'package:zto_trade_clone/features/market/domain/entity/stock.dart';

/// A feed that ticks only when a test says so, synchronously.
class ManualFeed implements MarketFeed {
  final _source = StreamController<MarketTick>.broadcast(sync: true);
  @override
  Stream<MarketTick> get ticks => _source.stream;
  void tick(Stock stock, int paise) =>
      _source.add((stock: stock, price: Money(paise)));
  @override
  void dispose() => _source.close();
  @override
  void setActive(bool value) {}
}
