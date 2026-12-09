import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:zto_trade_clone/app/navigation/app_navigator.dart';
import 'package:zto_trade_clone/core/domain/money.dart';
import 'package:zto_trade_clone/core/domain/quantity.dart';
import 'package:zto_trade_clone/core/domain/result.dart';
import 'package:zto_trade_clone/core/ui.dart';
import 'package:zto_trade_clone/features/holdings/domain/entity/portfolio_snapshot.dart';
import 'package:zto_trade_clone/features/holdings/domain/usecase/project_portfolio.dart';
import 'package:zto_trade_clone/features/holdings/presentation/bloc/portfolio_cubit.dart';
import 'package:zto_trade_clone/features/market/data/source/market_feed.dart';
import 'package:zto_trade_clone/features/market/data/repository/quote_repository.dart';
import 'package:zto_trade_clone/features/market/domain/entity/quote.dart';
import 'package:zto_trade_clone/features/market/domain/entity/stock.dart';
import 'package:zto_trade_clone/features/market/domain/repository/market_repository.dart';
import 'package:zto_trade_clone/features/market/presentation/navigation/market_navigator.dart';
import 'package:zto_trade_clone/features/market/presentation/screen/market_page.dart';
import 'package:zto_trade_clone/features/market/presentation/widgets/stock_row.dart';
import 'package:zto_trade_clone/features/trading/domain/entity/order.dart';
import 'package:zto_trade_clone/features/trading/domain/entity/trade_failure.dart';
import 'package:zto_trade_clone/features/trading/domain/entity/trading_account.dart';
import 'package:zto_trade_clone/features/trading/domain/repository/account_repository.dart';
import 'package:zto_trade_clone/features/trading/domain/usecase/place_order.dart';

class ManualFeed implements MarketFeed {
  final source = StreamController<({Stock stock, Money price})>.broadcast(
    sync: true,
  );
  @override
  Stream<({Stock stock, Money price})> get ticks => source.stream;
  void tick(Stock stock, int paise) =>
      source.add((stock: stock, price: Money(paise)));
  @override
  void dispose() => source.close();
  @override
  void setActive(bool value) {}
}

class Ledger implements AccountRepository {
  @override
  TradingAccount current = const TradingAccount.empty();
  final orders = <Receipt>[];
  @override
  Stream<TradingAccount> get changes => const Stream.empty();
  @override
  Future<List<Receipt>> history() async => orders;
  @override
  Future<Result<Receipt, TradeFailure>> execute(Order order) async {
    await Future<void>.delayed(const Duration(milliseconds: 80));
    if (current.validate(order) case final failure?) return Err(failure);
    current = current.execute(order);
    final receipt = Receipt(
      id: orders.length + 1,
      order: order,
      balance: current.balance,
    );
    orders.add(receipt);
    return Ok(receipt);
  }
}

void main() {
  late ManualFeed feed;
  late Quotes market;
  late Ledger ledger;
  setUp(() {
    feed = ManualFeed();
    market = Quotes(feed);
    ledger = Ledger();
  });
  tearDown(() async {
    await market.dispose();
    feed.dispose();
  });
  Widget shell(Widget child, Brightness brightness) => MultiRepositoryProvider(
    providers: [
      RepositoryProvider<MarketRepository>.value(value: market),
      RepositoryProvider<AccountRepository>.value(value: ledger),
      RepositoryProvider<PlaceOrder>.value(value: PlaceOrder(market, ledger)),
      RepositoryProvider<MarketNavigator>.value(value: const AppNavigator()),
    ],
    child: MaterialApp(
      theme: tradeTheme(brightness),
      home: Scaffold(body: child),
    ),
  );

  test(
    'subscriptions replay current quotes, skip unrelated ticks and cancel',
    () async {
      feed.tick(Stock.tcs, 100);
      final observed = <Quote>[];
      final sub = market.watch(Stock.tcs).listen(observed.add);
      feed.tick(Stock.infy, 101);
      feed.tick(Stock.tcs, 103);
      await Future<void>.delayed(Duration.zero);
      expect(observed.map((q) => q.price.paise), [100, 103]);
      expect(observed.last.previous, const Money(100));
      await sub.cancel();
      expect(market.activeSubscriptions, 0);
    },
  );

  test(
    'submit captures the latest quote and rejects a now unaffordable buy',
    () async {
      ledger.current = TradingAccount(const Money(1000000), {});
      final place = PlaceOrder(market, ledger);
      feed.tick(Stock.tcs, 99900);
      expect(
        market.latest(Stock.tcs).price * Quantity(10) < ledger.current.balance,
        isTrue,
      );
      feed.tick(Stock.tcs, 100100);
      final pending = place(Stock.tcs, Side.buy, Quantity(10));
      feed.tick(Stock.tcs, 99900);
      expect(
        await pending,
        isA<Err<Receipt, TradeFailure>>().having(
          (e) => e.failure,
          'failure',
          TradeFailure.funds,
        ),
      );
      expect(ledger.current.balance, const Money(1000000));
      expect(ledger.orders, isEmpty);
    },
  );

  testWidgets(
    'bursts produce a single internally consistent projection per frame',
    (t) async {
      for (final stock in [Stock.tcs, Stock.infy]) {
        ledger.current = ledger.current.execute(
          Order(
            stock: stock,
            side: Side.buy,
            quantity: Quantity(2),
            price: stock.close,
            time: DateTime.utc(2026),
          ),
        );
      }
      await t.pumpWidget(const SizedBox.shrink());
      final cubit = PortfolioCubit(ledger, market);
      final snapshots = <PortfolioSnapshot>[];
      final sub = cubit.stream.listen(snapshots.add);
      await t.idle(); // Drain the initial replay before injecting a burst.
      for (var i = 1; i <= 50; i++) {
        feed.tick(Stock.tcs, Stock.tcs.close.paise + i);
        feed.tick(Stock.infy, Stock.infy.close.paise - i);
      }
      expect(market.latest(Stock.tcs).price, Stock.tcs.close + const Money(50));
      await t.pump();
      expect(snapshots.single.totals.profit, Money.zero);
      expect(snapshots.single.rows[Stock.tcs]!.profit, const Money(100));
      expect(snapshots.single.rows[Stock.infy]!.profit, const Money(-100));
      feed.tick(Stock.infy, Stock.infy.close.paise + 100);
      await t.pump();
      expect(snapshots.last.ranking.symbols.first, Stock.infy);
      expect(snapshots.last.totals.profit, const Money(300));
      unawaited(sub.cancel());
      unawaited(cubit.close());
      await t.pump();
      expect(market.activeSubscriptions, 0);
    },
  );

  test('rank, row identity and aggregate follow the same price snapshot', () {
    for (final s in [Stock.tcs, Stock.infy, Stock.itc]) {
      ledger.current = ledger.current.execute(
        Order(
          stock: s,
          side: Side.buy,
          quantity: Quantity(5),
          price: s.close,
          time: DateTime.utc(2026),
        ),
      );
    }
    feed.tick(Stock.tcs, Stock.tcs.close.paise + 1);
    final before = projectPortfolio(ledger.current, market.snapshot);
    expect(before.ranking.symbols.first, Stock.tcs);
    feed.tick(Stock.infy, Stock.infy.close.paise + 2);
    final after = projectPortfolio(
      ledger.current,
      market.snapshot,
      previous: before,
    );
    expect(after.ranking.symbols.first, Stock.infy);
    expect(after.rows[Stock.itc], before.rows[Stock.itc]);
    expect(after.totals.profit, const Money(15));
    expect(
      after.totals.value,
      after.rows.values.fold(Money.zero, (a, r) => a + r.value),
    );
    expect(after.totals.value - after.totals.invested, after.totals.profit);
    expect(
      projectPortfolio(
        ledger.current,
        market.snapshot,
        sort: SortBy.value,
      ).ranking.symbols.first,
      Stock.tcs,
    );
  });

  testWidgets('reordering keeps correct quote binding and isolates updates', (
    tester,
  ) async {
    Widget rows(List<Stock> stocks) => shell(
      Column(children: [for (final s in stocks) StockRow(s, key: ValueKey(s))]),
      Brightness.dark,
    );
    await tester.pumpWidget(rows([Stock.tcs, Stock.infy]));
    const key = ValueKey('price-INFY');
    final unchanged = tester.widget<Text>(find.byKey(key));
    feed.tick(Stock.tcs, 12345);
    await tester.pump();
    expect(tester.widget<Text>(find.byKey(key)), same(unchanged));
    await tester.pumpWidget(rows([Stock.infy, Stock.tcs]));
    expect(
      find.descendant(
        of: find.byKey(const ValueKey(Stock.tcs)),
        matching: find.text('₹123.45'),
      ),
      findsOneWidget,
    );
    await tester.pumpWidget(rows([Stock.infy]));
    await tester.pump();
    expect(market.activeSubscriptions, 1);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  for (final theme in Brightness.values) {
    testWidgets(
      'ticket validation, live estimate, duplicate prevention and receipt in $theme',
      (t) async {
        await t.binding.setSurfaceSize(const Size(360, 800));
        addTearDown(() => t.binding.setSurfaceSize(null));
        await t.pumpWidget(shell(const MarketPage(), theme));
        await t.tap(find.text('TCS'));
        await t.pumpAndSettle();
        final field = find.byKey(const ValueKey('quantity'));
        final submit = find.byKey(const ValueKey('submit'));
        for (final text in ['0', '-2', '1.5', '99999']) {
          await t.enterText(field, text);
          await t.pump();
          expect(t.widget<FilledButton>(submit).onPressed, isNull);
        }
        await t.enterText(field, '2');
        feed.tick(Stock.tcs, 12345);
        await t.pump();
        expect(find.text('₹246.90'), findsOneWidget);
        await t.ensureVisible(submit);
        await t.tap(submit);
        await t.tap(submit);
        await t.pump();
        feed.tick(Stock.tcs, 70000);
        await t.pumpAndSettle();
        expect(find.text('Order filled'), findsOneWidget);
        expect(ledger.orders.single.order.price, const Money(12345));
        expect(find.text('₹246.90'), findsOneWidget);
        await t.pumpWidget(const SizedBox.shrink());
      },
    );
  }
}
