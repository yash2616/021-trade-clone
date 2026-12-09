import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:zto_trade_clone/core/domain/money.dart';
import 'package:zto_trade_clone/core/domain/quantity.dart';
import 'package:zto_trade_clone/features/market/data/repository/quote_book_repository.dart';
import 'package:zto_trade_clone/features/market/domain/entity/stock.dart';
import 'package:zto_trade_clone/features/trading/domain/entity/order.dart';
import 'package:zto_trade_clone/features/trading/domain/entity/trade_failure.dart';
import 'package:zto_trade_clone/features/trading/domain/entity/trading_account.dart';
import 'package:zto_trade_clone/features/trading/domain/usecase/place_order.dart';
import 'package:zto_trade_clone/features/trading/presentation/bloc/order_bloc.dart';
import 'package:zto_trade_clone/features/trading/presentation/bloc/order_event.dart';
import 'package:zto_trade_clone/features/trading/presentation/bloc/order_state.dart';

import '../../../support/fakes.dart';

void main() {
  late ManualFeed feed;
  late QuoteBookRepository market;
  late FakeAccountRepository account;
  setUp(() {
    feed = ManualFeed();
    market = QuoteBookRepository(feed);
    account = FakeAccountRepository(TradingAccount(const Money(100000), {}))
      ..delay = const Duration(milliseconds: 10);
  });
  tearDown(() async {
    await market.dispose();
    feed.dispose();
  });
  OrderBloc build() => OrderBloc(PlaceOrder(market, account));

  blocTest<OrderBloc, OrderState>(
    'fills once at the price at submission, dropping repeat taps',
    build: build,
    act: (bloc) async {
      feed.tick(Stock.tcs, 30000);
      final order = SubmitOrder(Stock.tcs, Side.buy, Quantity(2));
      bloc
        ..add(order)
        ..add(order);
      await pumpEventQueue();
      feed.tick(Stock.tcs, 45000); // Moves after submission: not used.
    },
    wait: const Duration(milliseconds: 50),
    expect: () => [
      isA<OrderSubmitting>(),
      isA<OrderFilled>().having(
        (s) => s.receipt.order.price,
        'fill price',
        const Money(30000),
      ),
    ],
    verify: (_) => expect(account.orders, hasLength(1)),
  );

  blocTest<OrderBloc, OrderState>(
    'an unaffordable order is rejected and can be dismissed',
    build: build,
    act: (bloc) async {
      feed.tick(Stock.tcs, 30000);
      bloc.add(SubmitOrder(Stock.tcs, Side.buy, Quantity(4)));
      await Future<void>.delayed(const Duration(milliseconds: 30));
      bloc.add(const DismissOrderFailure());
    },
    expect: () => [
      isA<OrderSubmitting>(),
      isA<OrderRejected>().having(
        (s) => s.failure,
        'failure',
        TradeFailure.funds,
      ),
      isA<OrderIdle>(),
    ],
  );
}
