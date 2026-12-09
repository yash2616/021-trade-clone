import 'package:zto_trade_clone/core/domain/result.dart';
import 'package:zto_trade_clone/features/trading/domain/entity/order.dart';
import 'package:zto_trade_clone/features/trading/domain/entity/trade_failure.dart';
import 'package:zto_trade_clone/features/trading/domain/entity/trading_account.dart';

abstract interface class AccountRepository {
  TradingAccount get current;
  Stream<TradingAccount> get changes;

  /// Validates [order] against the stored account and saves it, the new
  /// balance and holding in one transaction.
  Future<Result<Receipt, TradeFailure>> execute(Order order);
  Future<List<Receipt>> history();
}
