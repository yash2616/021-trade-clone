import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:zto_trade_clone/core/domain/money.dart';
import 'package:zto_trade_clone/core/domain/quantity.dart';
import 'package:zto_trade_clone/core/domain/result.dart';
import 'package:zto_trade_clone/features/market/data/repository/quote_repository.dart';
import 'package:zto_trade_clone/features/market/data/source/market_feed.dart';
import 'package:zto_trade_clone/features/market/domain/entity/stock.dart';
import 'package:zto_trade_clone/features/trading/domain/entity/order.dart';
import 'package:zto_trade_clone/features/trading/domain/entity/trade_failure.dart';
import 'package:zto_trade_clone/features/trading/domain/entity/trading_account.dart';
import 'package:zto_trade_clone/features/trading/domain/repository/account_repository.dart';
import 'package:zto_trade_clone/features/trading/presentation/bloc/ticket_cubit.dart';

class _Feed implements MarketFeed {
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

class _Account implements AccountRepository {
  _Account(this.current);
  @override
  TradingAccount current;
  final updates = StreamController<TradingAccount>.broadcast(sync: true);
  @override
  Stream<TradingAccount> get changes => updates.stream;
  @override
  Future<Result<Receipt, TradeFailure>> execute(Order order) =>
      throw UnimplementedError();
  @override
  Future<List<Receipt>> history() async => const [];
}

void main() {
  late _Feed feed;
  late Quotes market;
  setUp(() {
    feed = _Feed();
    market = Quotes(feed);
  });
  tearDown(() async {
    await market.dispose();
    feed.dispose();
  });

  test('the estimate follows the live price and the typed quantity', () async {
    final account = _Account(TradingAccount(const Money(100000), {}));
    final cubit = TicketCubit(market, account, Stock.tcs);
    await pumpEventQueue(); // The quote subscription starts asynchronously.
    feed.tick(Stock.tcs, 30000);
    expect(cubit.state.preview.value, const Money(30000));
    cubit.editQuantity('3');
    expect(cubit.state.preview.value, const Money(90000));
    expect(cubit.state.preview.cashAfter, const Money(10000));
    feed.tick(Stock.tcs, 40000);
    expect(cubit.state.preview.failure, TradeFailure.funds);
    expect(cubit.state.preview.shortfall, const Money(20000));
    await cubit.close();
  });

  test(
    'invalid input blocks submission and max fills what is affordable',
    () async {
      final account = _Account(TradingAccount(const Money(100000), {}));
      final cubit = TicketCubit(market, account, Stock.tcs);
      await pumpEventQueue(); // The quote subscription starts asynchronously.
      feed.tick(Stock.tcs, 30000);
      for (final raw in ['', '0', '-1', '1.5', 'abc']) {
        cubit.editQuantity(raw);
        expect(cubit.state.preview.canSubmit, isFalse, reason: raw);
      }
      cubit.fillMaximum();
      expect(cubit.state.input, '3');
      cubit.stepQuantity(-5);
      expect(cubit.state.input, '1');
      await cubit.close();
    },
  );

  test(
    'selling is limited by shares held, updated when the account changes',
    () async {
      final account = _Account(const TradingAccount.empty());
      final cubit = TicketCubit(market, account, Stock.tcs, side: Side.sell);
      expect(cubit.state.preview.failure, TradeFailure.shares);
      account.current = account.current.execute(
        Order(
          stock: Stock.tcs,
          side: Side.buy,
          quantity: Quantity(4),
          price: Stock.tcs.close,
          time: DateTime.utc(2026),
        ),
      );
      account.updates.add(account.current);
      expect(cubit.state.preview.canSubmit, isTrue);
      cubit.fillMaximum();
      expect(cubit.state.input, '4');
      await cubit.close();
    },
  );
}
