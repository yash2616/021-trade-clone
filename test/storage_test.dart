import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:zto_trade_clone/core/domain/money.dart';
import 'package:zto_trade_clone/core/domain/quantity.dart';
import 'package:zto_trade_clone/core/services/database/implementation/sqlite_database_service.dart';
import 'package:zto_trade_clone/features/market/domain/entity/stock.dart';
import 'package:zto_trade_clone/features/trading/data/repository/sql_account_repository.dart';
import 'package:zto_trade_clone/features/trading/data/source/local/account_local_data_source.dart';
import 'package:zto_trade_clone/features/trading/domain/entity/order.dart';
import 'package:zto_trade_clone/features/trading/domain/entity/trade_failure.dart';
import 'package:zto_trade_clone/features/trading/domain/entity/trading_account.dart';
import 'package:zto_trade_clone/features/watchlist/data/repository/sql_watchlist_repository.dart';
import 'package:zto_trade_clone/features/watchlist/data/source/local/watchlist_local_data_source.dart';
import 'package:zto_trade_clone/features/watchlist/domain/entity/watchlist_edit.dart';

void main() {
  sqfliteFfiInit();
  late Directory dir;
  late SqliteDatabaseService db;
  late SqlAccount account;
  Future<void> open() async {
    db = await SqliteDatabaseService.open(
      databaseFactoryFfi,
      location: '${dir.path}/test.db',
    );
    account = await SqlAccount.load(AccountLocalDataSource(db));
  }

  Future<void> close() async {
    await account.dispose();
    await db.close();
  }

  setUp(() async {
    dir = await Directory.systemTemp.createTemp();
    await open();
  });
  tearDown(() async {
    await close();
    await dir.delete(recursive: true);
  });
  final order = Order(
    stock: Stock.tcs,
    side: Side.buy,
    quantity: Quantity(1),
    price: const Money(60000000),
    time: DateTime.utc(2026),
  );

  test('concurrent orders serialize, only one can afford execution', () async {
    final both = [account.execute(order), account.execute(order)];
    await expectLater(Future.wait(both), throwsA(TradeFailure.funds));
    await close();
    await open();
    expect(account.current.balance, const Money(40000000));
    expect(account.current.held(Stock.tcs), Quantity(1));
    expect((await account.history()).single.order, order);
  });

  test('order insert failure rolls back both wallet and inventory', () async {
    final handle = await databaseFactoryFfi.openDatabase('${dir.path}/test.db');
    await handle.execute(
      "CREATE TRIGGER fail BEFORE INSERT ON orders BEGIN SELECT RAISE(ABORT,'injected'); END",
    );
    await expectLater(account.execute(order), throwsA(TradeFailure.storage));
    expect(account.current.balance, TradingAccount.initialBalance);
    await close();
    await open();
    expect(account.current.balance, TradingAccount.initialBalance);
    expect(account.current.holdings, isEmpty);
    expect(await account.history(), isEmpty);
  });

  test(
    'watchlists preserve order, membership and deletion across launches',
    () async {
      final lists = SqlLists(WatchlistLocalDataSource(db));
      await lists.apply(const NameList(0, 'Second'));
      await lists.apply(const NameList(1, 'First'));
      await lists.apply(const SetStocks(2, [Stock.tcs]));
      await lists.apply(const SetStocks(1, [Stock.infy, Stock.tcs]));
      await close();
      await open();
      final restored = SqlLists(WatchlistLocalDataSource(db));
      final rows = await restored.read();
      expect(rows.first.name, 'First');
      expect(rows.first.stocks, [Stock.infy, Stock.tcs]);
      expect(rows.last.stocks, [Stock.tcs]);
      await restored.apply(const DeleteList(1));
      await restored.apply(const DeleteList(2));
      await close();
      await open();
      expect(await SqlLists(WatchlistLocalDataSource(db)).read(), isEmpty);
      expect(await db.query('items'), isEmpty);
    },
  );

  test('debug fixtures replay from the initial account', () async {
    await account.reset(populate: true);
    final replay = (await account.history()).reversed.fold(
      const TradingAccount.empty(),
      (a, r) => a.execute(r.order),
    );
    expect(replay.holdings, account.current.holdings);
    expect(replay.balance, account.current.balance);
    expect(replay.holdings, hasLength(10));
    await account.reset(populate: false);
    expect(await account.history(), isEmpty);
  });
}
