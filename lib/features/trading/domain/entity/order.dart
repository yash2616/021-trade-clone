import 'package:zto_trade_clone/features/market/domain/entity/stock.dart';

enum Side { buy, sell }

typedef Order = ({
  Stock stock,
  Side side,
  int quantity,
  int price,
  DateTime time,
});
typedef Receipt = ({int id, Order order, int balance});
