import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:zto_trade_clone/core/domain/money.dart';
import 'package:zto_trade_clone/core/domain/quantity.dart';
import 'package:zto_trade_clone/core/domain/result.dart';
import 'package:zto_trade_clone/app/database.dart';
import 'package:zto_trade_clone/core/services/database/implementation/sqlite_database_service.dart';
import 'package:zto_trade_clone/core/services/database/contract/database_service.dart';
import 'package:zto_trade_clone/features/market/domain/entity/stock.dart';
import 'package:zto_trade_clone/features/trading/data/repository/sqlite_account_repository.dart';
import 'package:zto_trade_clone/features/trading/data/source/local/account_local_data_source.dart';
import 'package:zto_trade_clone/features/trading/domain/entity/order.dart';
import 'package:zto_trade_clone/features/trading/domain/entity/trade_failure.dart';
import 'package:zto_trade_clone/features/trading/domain/entity/trading_account.dart';
import 'package:zto_trade_clone/features/watchlist/data/repository/sqlite_watchlist_repository.dart';
import 'package:zto_trade_clone/features/watchlist/domain/entity/watchlist.dart';
import 'package:zto_trade_clone/features/watchlist/data/source/local/watchlist_local_data_source.dart';
import 'package:zto_trade_clone/features/watchlist/domain/entity/watchlist_edit.dart';
import 'package:zto_trade_clone/features/watchlist/domain/entity/watchlist_failure.dart';
import 'package:zto_trade_clone/features/watchlist/domain/entity/watchlist_name.dart';

void main() {
  sqfliteFfiInit();
  late Directory dir;
  late DatabaseService db;
  late SqliteAccountRepository account;
  Future<void> open() async {
    db = await openAppDatabase(
      databaseFactoryFfi,
      location: '${dir.path}/test.db',
    );
    account = await SqliteAccountRepository.load(AccountLocalDataSource(db));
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
    final both = await Future.wait([
      account.execute(order),
      account.execute(order),
    ]);
    expect(both.whereType<Ok<Receipt, TradeFailure>>(), hasLength(1));
    expect(
      both.whereType<Err<Receipt, TradeFailure>>().single.failure,
      TradeFailure.funds,
    );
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
    expect(
      await account.execute(order),
      isA<Err<Receipt, TradeFailure>>().having(
        (e) => e.failure,
        'failure',
        TradeFailure.storage,
      ),
    );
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
      final lists = SqliteWatchlistRepository(WatchlistLocalDataSource(db));
      WatchlistName name(String raw) => (WatchlistName.parse(
        raw,
      ) as Ok<WatchlistName, WatchlistFailure>).value;
      await lists.apply(CreateWatchlist(name('Second')));
      await lists.apply(RenameWatchlist(1, name('First')));
      await lists.apply(const SetWatchlistStocks(2, [Stock.tcs]));
      await lists.apply(const SetWatchlistStocks(1, [Stock.infy, Stock.tcs]));
      // The database is the final guard against a duplicate name.
      expect(
        await lists.apply(RenameWatchlist(2, name('FIRST'))),
        isA<Err<List<Watchlist>, WatchlistFailure>>().having(
          (e) => e.failure,
          'failure',
          WatchlistFailure.duplicateName,
        ),
      );
      await close();
      await open();
      final restored = SqliteWatchlistRepository(WatchlistLocalDataSource(db));
      final rows = await restored.read();
      expect(rows.first.name.value, 'First');
      expect(rows.last.name.value, 'Second');
      expect(rows.first.stocks, [Stock.infy, Stock.tcs]);
      expect(rows.last.stocks, [Stock.tcs]);
      await restored.apply(const DeleteWatchlist(1));
      await restored.apply(const DeleteWatchlist(2));
      await close();
      await open();
      expect(
        await SqliteWatchlistRepository(WatchlistLocalDataSource(db)).read(),
        isEmpty,
      );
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

  test('damaged rows are skipped instead of blocking launch', () async {
    final handle = await databaseFactoryFfi.openDatabase('${dir.path}/test.db');
    await handle.insert('holdings', {
      'symbol': 'DELISTED',
      'quantity': 3,
      'cost': 300,
    });
    await handle.insert('orders', {
      'symbol': 'DELISTED',
      'side': 'buy',
      'quantity': 3,
      'price': 100,
      'executed': 0,
      'balance': 0,
    });
    await handle.insert('items', {
      'list_id': 1,
      'symbol': 'DELISTED',
      'position': 9,
    });
    await close();
    await open();
    expect(account.current.holdings, isEmpty);
    expect(await account.history(), isEmpty);
    final lists = await SqliteWatchlistRepository(WatchlistLocalDataSource(db))
        .read();
    expect(lists.single.stocks, [
      Stock.reliance,
      Stock.tcs,
      Stock.infy,
      Stock.hdfc,
    ]);
  });

  test('upgrades run only the new steps and keep existing data', () async {
    await account.execute(order);
    await close();
    final ran = <int>[];
    final upgrade = [
      ...appMigrations,
      Migration(2, 'Add a note column', (db) async {
        ran.add(2);
        await db.execute('ALTER TABLE orders ADD COLUMN note TEXT');
      }),
    ];
    Future<DatabaseService> openWith(List<Migration> migrations) =>
        SqliteDatabaseService.open(
          databaseFactoryFfi,
          location: '${dir.path}/test.db',
          migrations: migrations,
        );
    db = await openWith(upgrade);
    account = await SqliteAccountRepository.load(AccountLocalDataSource(db));
    expect(ran, [2]);
    expect(await account.history(), hasLength(1));
    expect(account.current.held(Stock.tcs), Quantity(1));
    await close();
    // An older app must refuse a newer file rather than reset its data.
    await expectLater(openWith(appMigrations), throwsA(isA<DatabaseFailure>()));
    db = await openWith(upgrade);
    account = await SqliteAccountRepository.load(AccountLocalDataSource(db));
    expect(ran, [2]);
  });
}
