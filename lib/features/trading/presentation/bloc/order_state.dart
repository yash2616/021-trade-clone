import 'package:zto_trade_clone/features/trading/domain/entity/order.dart';
import 'package:zto_trade_clone/features/trading/domain/entity/trade_failure.dart';

typedef Execution = ({bool busy, TradeFailure? failure, Receipt? receipt});
