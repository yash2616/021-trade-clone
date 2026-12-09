import 'package:zto_trade_clone/features/market/domain/entity/stock.dart';

typedef Quote = ({
  Stock stock,
  int price,
  int previous,
  int sequence,
  DateTime time,
});
typedef MarketSnapshot = Map<Stock, Quote>;
