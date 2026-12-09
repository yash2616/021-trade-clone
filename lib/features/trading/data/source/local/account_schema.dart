import 'package:zto_trade_clone/core/services/database/contract/database_service.dart';
import 'package:zto_trade_clone/features/trading/domain/entity/trading_account.dart';

/// Tables owned by the trading feature. Add a new [Migration] for every
/// change; never edit one that has shipped.
final accountMigrations = [
  Migration(1, 'Wallet, holdings and orders', (db) async {
    await db.execute(
      'CREATE TABLE wallet (id INTEGER PRIMARY KEY CHECK(id=1), balance INTEGER NOT NULL CHECK(balance>=0))',
    );
    await db.insert('wallet', {
      'id': 1,
      'balance': TradingAccount.initialBalance.paise,
    });
    await db.execute(
      'CREATE TABLE holdings (symbol TEXT PRIMARY KEY, quantity INTEGER NOT NULL CHECK(quantity>0), cost INTEGER NOT NULL CHECK(cost>0))',
    );
    await db.execute(
      '''CREATE TABLE orders (id INTEGER PRIMARY KEY AUTOINCREMENT, symbol TEXT NOT NULL,
        side TEXT NOT NULL, quantity INTEGER NOT NULL, price INTEGER NOT NULL, executed INTEGER NOT NULL, balance INTEGER NOT NULL)''',
    );
  }),
];
