import 'dart:async';

import 'package:sqflite/sqflite.dart';

import '../../market/domain/market.dart';
import '../domain/trading.dart';

class SqlAccount implements AccountRepository {
  SqlAccount._(this.db, this._current);
  final Database db;
  TradingAccount _current;
  final _updates = StreamController<TradingAccount>.broadcast(sync: true);

  static Future<SqlAccount> load(Database db) async =>
      SqlAccount._(db, await _read(db));

  static Future<TradingAccount> _read(DatabaseExecutor db) async {
    final balance = (await db.query('wallet')).single['balance'] as int;
    final positions = <Stock, Holding>{};
    for (final row in await db.query('holdings')) {
      final s = Stock.parse(row['symbol'] as String);
      positions[s] = (
        stock: s,
        quantity: row['quantity'] as int,
        cost: row['cost'] as int,
      );
    }
    return TradingAccount(balance, positions);
  }

  @override
  TradingAccount get current => _current;
  @override
  Stream<TradingAccount> get changes => _updates.stream;

  void _publish(TradingAccount value) {
    _current = value;
    if (!_updates.isClosed) _updates.add(value);
  }

  Future<Receipt> _apply(Transaction tx, TradingAccount next, Order o) async {
    final h = next.holdings[o.stock];
    await tx.update('wallet', {'balance': next.balance}, where: 'id=1');
    if (h == null) {
      await tx.delete(
        'holdings',
        where: 'symbol=?',
        whereArgs: [o.stock.symbol],
      );
    } else {
      await tx.insert('holdings', {
        'symbol': h.stock.symbol,
        'quantity': h.quantity,
        'cost': h.cost,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    final id = await tx.insert('orders', {
      'symbol': o.stock.symbol,
      'quantity': o.quantity,
      'price': o.price,
      'side': o.side.name,
      'executed': o.time.millisecondsSinceEpoch,
      'balance': next.balance,
    });
    return (id: id, order: o, balance: next.balance);
  }

  @override
  Future<Receipt> execute(Order order) async {
    try {
      final (next, receipt) = await db.transaction((tx) async {
        final next = (await _read(tx)).execute(order);
        return (next, await _apply(tx, next, order));
      });
      _publish(next);
      return receipt;
    } on DatabaseException {
      throw TradeFailure.storage;
    }
  }

  @override
  Future<List<Receipt>> history() async => [
    for (final row in await db.query('orders', orderBy: 'id DESC'))
      (
        id: row['id'] as int,
        balance: row['balance'] as int,
        order: (
          stock: Stock.parse(row['symbol'] as String),
          side: Side.values.byName(row['side'] as String),
          price: row['price'] as int,
          quantity: row['quantity'] as int,
          time: DateTime.fromMillisecondsSinceEpoch(
            row['executed'] as int,
            isUtc: true,
          ),
        ),
      ),
  ];

  /// Debug fixtures travel through the same ledger writes as real orders.
  Future<void> reset({required bool populate}) async {
    final next = await db.transaction((tx) async {
      await tx.delete('orders');
      await tx.delete('holdings');
      var a = const TradingAccount.empty();
      await tx.update('wallet', {'balance': a.balance});
      if (populate) {
        for (final s in Stock.values) {
          final order = (
            stock: s,
            side: Side.buy,
            quantity: 10,
            price: s.close,
            time: DateTime.now().toUtc(),
          );
          a = a.execute(order);
          await _apply(tx, a, order);
        }
      }
      return a;
    });
    _publish(next);
  }

  Future<void> dispose() => _updates.close();
}
