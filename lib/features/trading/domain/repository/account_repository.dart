import 'package:zto_trade_clone/features/trading/domain/entity/order.dart';
import 'package:zto_trade_clone/features/trading/domain/entity/trading_account.dart';

abstract interface class AccountRepository {
  TradingAccount get current;
  Stream<TradingAccount> get changes;
  Future<Receipt> execute(Order order);
  Future<List<Receipt>> history();
}
