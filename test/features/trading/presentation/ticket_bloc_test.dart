import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:zto_trade_clone/core/domain/money.dart';
import 'package:zto_trade_clone/core/domain/quantity.dart';
import 'package:zto_trade_clone/features/market/data/repository/quote_book_repository.dart';
import 'package:zto_trade_clone/features/market/domain/entity/stock.dart';
import 'package:zto_trade_clone/features/trading/domain/entity/order.dart';
import 'package:zto_trade_clone/features/trading/domain/entity/trade_failure.dart';
import 'package:zto_trade_clone/features/trading/domain/entity/trading_account.dart';
import 'package:zto_trade_clone/features/trading/presentation/bloc/ticket_bloc.dart';
import 'package:zto_trade_clone/features/trading/presentation/bloc/ticket_event.dart';
import 'package:zto_trade_clone/features/trading/presentation/bloc/ticket_state.dart';

import '../../../support/fakes.dart';

void main() {
  late ManualFeed feed;
  late QuoteBookRepository market;
  setUp(() {
    feed = ManualFeed();
    market = QuoteBookRepository(feed);
  });
  tearDown(() async {
    await market.dispose();
    feed.dispose();
  });

  Matcher estimate(String input, int value, TradeFailure? failure) =>
      isA<TicketState>()
          .having((s) => s.input, 'input', input)
          .having((s) => s.preview.value.paise, 'value', value)
          .having((s) => s.preview.failure, 'failure', failure);

  blocTest<TicketBloc, TicketState>(
    'the estimate follows the live price and the typed quantity',
    build: () => TicketBloc(
      market,
      FakeAccountRepository(TradingAccount(const Money(100000), {})),
      Stock.tcs,
    ),
    act: (bloc) async {
      bloc.add(const TicketSubscriptionRequested());
      await pumpEventQueue();
      feed.tick(Stock.tcs, 30000);
      bloc.add(const TicketQuantityChanged('3'));
      await pumpEventQueue();
      feed.tick(Stock.tcs, 40000);
    },
    expect: () => [
      estimate('1', 30000, null),
      estimate('3', 90000, null),
      estimate('3', 120000, TradeFailure.funds),
    ],
    verify: (bloc) {
      expect(bloc.state.preview.shortfall, const Money(20000));
      expect(bloc.state.preview.canSubmit, isFalse);
    },
  );

  blocTest<TicketBloc, TicketState>(
    'invalid input blocks submission; max and steps stay in range',
    build: () => TicketBloc(
      market,
      FakeAccountRepository(TradingAccount(const Money(100000), {})),
      Stock.tcs,
    ),
    act: (bloc) async {
      bloc.add(const TicketSubscriptionRequested());
      await pumpEventQueue();
      feed.tick(Stock.tcs, 30000);
      for (final raw in ['', '0', '-1', '1.5', 'abc']) {
        bloc.add(TicketQuantityChanged(raw));
        await pumpEventQueue();
        expect(bloc.state.preview.canSubmit, isFalse, reason: raw);
      }
      bloc.add(const TicketMaximumRequested());
      await pumpEventQueue();
      expect(bloc.state.input, '3');
      bloc.add(const TicketQuantityStepped(-5));
    },
    verify: (bloc) => expect(bloc.state.input, '1'),
  );

  late FakeAccountRepository account;
  blocTest<TicketBloc, TicketState>(
    'selling is limited by shares held and follows account changes',
    setUp: () => account = FakeAccountRepository(),
    build: () => TicketBloc(market, account, Stock.tcs, side: Side.sell),
    act: (bloc) async {
      expect(bloc.state.preview.failure, TradeFailure.shares);
      bloc.add(const TicketSubscriptionRequested());
      await pumpEventQueue();
      account.publish(
        account.current.execute(
          Order(
            stock: Stock.tcs,
            side: Side.buy,
            quantity: Quantity(4),
            price: Stock.tcs.close,
            time: DateTime.utc(2026),
          ),
        ),
      );
      bloc.add(const TicketMaximumRequested());
    },
    verify: (bloc) {
      expect(bloc.state.input, '4');
      expect(bloc.state.preview.canSubmit, isTrue);
    },
  );

  blocTest<TicketBloc, TicketState>(
    'switching side re-checks the same quantity',
    build: () => TicketBloc(market, FakeAccountRepository(), Stock.tcs),
    act: (bloc) => bloc.add(const TicketSideChanged(Side.sell)),
    expect: () => [
      isA<TicketState>()
          .having((s) => s.side, 'side', Side.sell)
          .having((s) => s.preview.failure, 'failure', TradeFailure.shares),
    ],
  );
}
