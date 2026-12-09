import 'dart:async';

import 'package:zto_trade_clone/core/domain/quantity.dart';
import 'package:zto_trade_clone/core/domain/result.dart';
import 'package:zto_trade_clone/core/services/database/contract/database_service.dart';
import 'package:zto_trade_clone/features/market/domain/entity/stock.dart';

import '../../domain/entity/order.dart';
import '../../domain/entity/trade_failure.dart';
import '../../domain/entity/trading_account.dart';
import '../../domain/repository/account_repository.dart';
import '../../domain/repository/demo_account.dart';
import '../source/local/account_local_data_source.dart';

class SqliteAccountRepository implements AccountRepository, DemoAccount {
  SqliteAccountRepository._(this._storage, this._current);
  final AccountLocalDataSource _storage;
  TradingAccount _current;
  final _updates = StreamController<TradingAccount>.broadcast(sync: true);

  static Future<SqliteAccountRepository> load(
    AccountLocalDataSource storage,
  ) async => SqliteAccountRepository._(storage, await storage.read());

  @override
  TradingAccount get current => _current;

  @override
  Stream<TradingAccount> get changes => _updates.stream;

  void _publish(TradingAccount value) {
    _current = value;
    if (!_updates.isClosed) _updates.add(value);
  }

  @override
  Future<Result<Receipt, TradeFailure>> execute(Order order) async {
    try {
      final (next, receipt) = await _storage.transaction((tx) async {
        final next = (await tx.read()).execute(order);
        return (next, await tx.save(order, next));
      });
      _publish(next);
      return Ok(receipt);
    } on TradeFailure catch (failure) {
      // Raised inside the transaction, which has already rolled back.
      return Err(failure);
    } on DatabaseFailure {
      return const Err(TradeFailure.storage);
    }
  }

  @override
  Future<List<Receipt>> history() => _storage.history();

  @override
  Future<void> reset({required bool populate}) async {
    final next = await _storage.transaction((tx) async {
      var account = const TradingAccount.empty();
      await tx.reset(account.balance);
      if (populate) {
        for (final stock in Stock.values) {
          final order = Order(
            stock: stock,
            side: Side.buy,
            quantity: Quantity(10),
            price: stock.close,
            time: DateTime.now().toUtc(),
          );
          account = account.execute(order);
          await tx.save(order, account);
        }
      }
      return account;
    });
    _publish(next);
  }

  Future<void> dispose() => _updates.close();
}
