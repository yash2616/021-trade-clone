import 'dart:async';

import 'package:zto_trade_clone/core/domain/money.dart';
import 'package:zto_trade_clone/core/domain/result.dart';
import 'package:zto_trade_clone/features/market/data/models/market_tick.dart';
import 'package:zto_trade_clone/features/market/data/source/market_feed.dart';
import 'package:zto_trade_clone/features/market/domain/entity/stock.dart';
import 'package:zto_trade_clone/features/trading/domain/entity/order.dart';
import 'package:zto_trade_clone/features/trading/domain/entity/trade_failure.dart';
import 'package:zto_trade_clone/features/trading/domain/entity/trading_account.dart';
import 'package:zto_trade_clone/features/trading/domain/repository/account_repository.dart';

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

/// An in-memory account. Fills validate like the real repository and
/// publish the new account, optionally after [delay].
class FakeAccountRepository implements AccountRepository {
  FakeAccountRepository([this.current = const TradingAccount.empty()]);

  @override
  TradingAccount current;
  Duration delay = Duration.zero;
  final orders = <Receipt>[];
  final _changes = StreamController<TradingAccount>.broadcast(sync: true);

  @override
  Stream<TradingAccount> get changes => _changes.stream;

  /// Replaces the account as if another screen had traded.
  void publish(TradingAccount next) => _changes.add(current = next);

  @override
  Future<Result<Receipt, TradeFailure>> execute(Order order) async {
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    if (current.validate(order) case final failure?) return Err(failure);
    final receipt = Receipt(
      id: orders.length + 1,
      order: order,
      balance: (current = current.execute(order)).balance,
    );
    orders.add(receipt);
    _changes.add(current);
    return Ok(receipt);
  }

  @override
  Future<List<Receipt>> history() async => orders.reversed.toList();
}
