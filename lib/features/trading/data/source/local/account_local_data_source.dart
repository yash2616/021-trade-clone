import 'package:zto_trade_clone/core/domain/money.dart';
import 'package:zto_trade_clone/core/services/database/contract/database_service.dart';
import 'package:zto_trade_clone/features/trading/domain/entity/order.dart';
import 'package:zto_trade_clone/features/trading/domain/entity/trading_account.dart';

import '../../models/account_rows.dart';

class AccountLocalDataSource {
  const AccountLocalDataSource(this._database);
  final DatabaseService _database;

  Future<TradingAccount> read() => transaction((storage) => storage.read());

  Future<T> transaction<T>(Future<T> Function(AccountTransaction tx) action) =>
      _database.transaction((tx) => action(AccountTransaction._(tx)));

  Future<List<Receipt>> history() async => (await _database.query(
    'orders',
    orderBy: 'id DESC',
  )).map(decodeReceipt).nonNulls.toList();
}

class AccountTransaction {
  const AccountTransaction._(this._tx);
  final DatabaseExecutor _tx;

  Future<TradingAccount> read() async {
    final balance = Money((await _tx.query('wallet')).single['balance'] as int);
    final holdings = (await _tx.query('holdings')).map(decodeHolding).nonNulls;
    return TradingAccount(balance, {for (final h in holdings) h.stock: h});
  }

  Future<Receipt> save(Order order, TradingAccount account) async {
    await _tx.update('wallet', {
      'balance': account.balance.paise,
    }, where: 'id=1');
    final holding = account.holdings[order.stock];
    if (holding == null) {
      await _tx.delete(
        'holdings',
        where: 'symbol=?',
        whereArgs: [order.stock.symbol],
      );
    } else {
      await _tx.insert('holdings', encodeHolding(holding), replace: true);
    }
    final id = await _tx.insert('orders', encodeOrder(order, account.balance));
    return Receipt(id: id, order: order, balance: account.balance);
  }

  Future<void> reset(Money balance) async {
    await _tx.delete('orders');
    await _tx.delete('holdings');
    await _tx.update('wallet', {'balance': balance.paise}, where: 'id=1');
  }
}
