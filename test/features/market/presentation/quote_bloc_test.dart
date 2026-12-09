import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:zto_trade_clone/core/domain/money.dart';
import 'package:zto_trade_clone/features/market/data/repository/quote_book_repository.dart';
import 'package:zto_trade_clone/features/market/domain/entity/stock.dart';
import 'package:zto_trade_clone/features/market/presentation/bloc/quote_bloc.dart';
import 'package:zto_trade_clone/features/market/presentation/bloc/quote_event.dart';
import 'package:zto_trade_clone/features/market/presentation/bloc/quote_state.dart';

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

  test('starts at the latest quote before subscribing', () {
    feed.tick(Stock.tcs, 1234);
    final bloc = QuoteBloc(market, Stock.tcs);
    expect(bloc.state.quote.price, const Money(1234));
    bloc.close();
  });

  blocTest<QuoteBloc, QuoteState>(
    'emits only its own stock and cancels on close',
    build: () => QuoteBloc(market, Stock.tcs),
    act: (bloc) async {
      bloc.add(const QuoteSubscriptionRequested());
      await pumpEventQueue();
      feed.tick(Stock.infy, 500);
      feed.tick(Stock.tcs, 1000);
      feed.tick(Stock.tcs, 1001);
    },
    expect: () => [
      isA<QuoteState>().having((s) => s.quote.price.paise, 'price', 1000),
      isA<QuoteState>()
          .having((s) => s.quote.price.paise, 'price', 1001)
          .having((s) => s.quote.tick, 'tick', 1),
    ],
    verify: (_) async {
      await pumpEventQueue();
      expect(market.activeSubscriptions, 0);
    },
  );
}
