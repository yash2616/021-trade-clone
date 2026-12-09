import 'package:zto_trade_clone/core/domain/money.dart';
import 'package:zto_trade_clone/features/market/domain/entity/quote.dart';
import 'package:zto_trade_clone/features/market/domain/entity/stock.dart';

abstract interface class MarketRepository {
  Quote latest(Stock stock);
  MarketSnapshot get snapshot;

  /// The latest prices of [stock], oldest first.
  List<Money> recent(Stock stock);

  /// Recent composite levels in hundredths of a point, oldest first.
  List<int> get composite;
  Stream<Quote> watch(Stock stock);
  Stream<MarketSnapshot> watchMarket();
}
