import 'package:zto_trade_clone/core/domain/quantity.dart';
import 'package:zto_trade_clone/core/domain/result.dart';
import 'package:zto_trade_clone/features/market/domain/entity/stock.dart';
import 'package:zto_trade_clone/features/market/domain/repository/market_repository.dart';
import 'package:zto_trade_clone/features/trading/domain/entity/order.dart';
import 'package:zto_trade_clone/features/trading/domain/entity/trade_failure.dart';
import 'package:zto_trade_clone/features/trading/domain/repository/account_repository.dart';

class PlaceOrder {
  const PlaceOrder(this.market, this.account, {this.now = DateTime.now});
  final MarketRepository market;
  final AccountRepository account;
  final DateTime Function() now;

  /// Fills at the latest price, read before anything is awaited, so the
  /// order uses the LTP at the moment of submission.
  Future<Result<Receipt, TradeFailure>> call(
    Stock stock,
    Side side,
    Quantity quantity,
  ) {
    // Capture before the first await or queued database operation.
    final quote = market.latest(stock);
    return account.execute(
      Order(
        stock: stock,
        side: side,
        quantity: quantity,
        price: quote.price,
        time: now().toUtc(),
      ),
    );
  }
}
