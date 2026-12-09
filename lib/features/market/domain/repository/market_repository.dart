import 'package:zto_trade_clone/features/market/domain/entity/quote.dart';
import 'package:zto_trade_clone/features/market/domain/entity/stock.dart';

abstract interface class MarketRepository {
  Quote latest(Stock stock);
  MarketSnapshot get snapshot;
  List<int> recent(Stock stock);
  List<int> get composite;
  Stream<Quote> watch(Stock stock);
  Stream<MarketSnapshot> watchMarket();
}
