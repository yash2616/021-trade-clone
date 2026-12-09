import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:zto_trade_clone/features/market/data/repository/quote_book_repository.dart';
import 'package:zto_trade_clone/features/market/data/source/local/mock_market_feed.dart';
import 'package:zto_trade_clone/features/market/domain/entity/market_scenario.dart';
import 'package:zto_trade_clone/features/market/domain/entity/stock.dart';

void main() {
  test(
    'one bounded feed supports lifecycle, stress rates and repeatable crossings',
    () => fakeAsync((t) {
      final feed = MockMarketFeed();
      final quotes = QuoteBookRepository(feed);
      final seen = <Stock, int>{};
      final sub = feed.ticks.listen((tick) {
        seen.update(tick.stock, (n) => n + 1, ifAbsent: () => 1);
        expectSync(
          tick.price.paise,
          inInclusiveRange(
            tick.stock.close.paise * 8 ~/ 10,
            tick.stock.close.paise * 12 ~/ 10,
          ),
        );
      });
      feed.setActive(true);
      for (final rate in feed.supportedRates) {
        seen.clear();
        feed.configure(rate: rate, scenario: MarketScenario.volatile);
        t.elapse(const Duration(seconds: 10));
        expect(seen.length, 10);
        expect(seen.values, everyElement(rate * 10));
      }
      feed.setActive(false);
      final previous = quotes.ticksReceived;
      t.elapse(const Duration(seconds: 1));
      expect(quotes.ticksReceived, previous);
      feed.configure(scenario: MarketScenario.crossover, rate: 1);
      feed.setActive(true);
      t.elapse(const Duration(seconds: 1));
      expect(quotes.latest(Stock.tcs).price < Stock.tcs.close, isTrue);
      t.elapse(const Duration(seconds: 3));
      expect(quotes.latest(Stock.tcs).price > Stock.tcs.close, isTrue);
      feed.configure(paused: true);
      final book = quotes.snapshot;
      t.elapse(const Duration(seconds: 1));
      expect(quotes.snapshot, same(book));
      unawaited(sub.cancel());
      unawaited(quotes.dispose());
      feed.dispose();
      t.flushMicrotasks();
      expect(t.periodicTimerCount, 0);
    }),
  );
}
