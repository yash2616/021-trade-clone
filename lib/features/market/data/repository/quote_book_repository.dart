import 'dart:async';

import 'package:zto_trade_clone/core/domain/money.dart';
import 'package:zto_trade_clone/features/market/data/source/market_feed.dart';
import 'package:zto_trade_clone/features/market/data/models/market_tick.dart';
import 'package:zto_trade_clone/features/market/domain/entity/quote.dart';
import 'package:zto_trade_clone/features/market/domain/entity/stock.dart';
import 'package:zto_trade_clone/features/market/domain/repository/market_feed_control.dart';
import 'package:zto_trade_clone/features/market/domain/repository/market_repository.dart';
import 'package:zto_trade_clone/features/market/domain/usecase/composite_level.dart';

class QuoteBookRepository implements MarketRepository, MarketDiagnostics {
  QuoteBookRepository(
    MarketFeed feed, {
    DateTime Function() now = DateTime.now,
  }) {
    _book = Map.unmodifiable({
      for (final s in Stock.values) s: Quote.opening(s, now()),
    });
    _subscription = feed.ticks.listen((tick) {
      final s = tick.stock;
      final q = Quote(
        stock: s,
        price: tick.price,
        previous: latest(s).price,
        sequence: ++_sequence,
        time: now(),
      );
      _book = Map.unmodifiable({..._book, s: q});
      _history[s] = _append(_history[s]!, q.price);
      // Sample once per full rotation so no stock dominates the miniature.
      if (_sequence % Stock.values.length == 0) {
        _composite = _append(_composite, compositeLevel(_book));
      }
      _symbols[s]!.add(q);
      _all.add(_book);
    });
  }

  final _history = {
    for (final s in Stock.values) s: <Money>[s.close],
  };
  List<int> _composite = const [compositeBase];

  List<T> _append<T>(List<T> old, T value) =>
      List<T>.unmodifiable([...old.skip(old.length >= 48 ? 1 : 0), value]);

  @override
  List<Money> recent(Stock stock) => _history[stock]!;

  @override
  List<int> get composite => _composite;

  int _sequence = 0;
  int _listeners = 0;
  @override
  int get ticksReceived => _sequence;
  @override
  int get activeSubscriptions => _listeners;
  late MarketSnapshot _book;
  late final StreamSubscription<MarketTick> _subscription;
  final _symbols = {
    for (final s in Stock.values)
      s: StreamController<Quote>.broadcast(sync: true),
  };
  final _all = StreamController<MarketSnapshot>.broadcast(sync: true);

  @override
  Quote latest(Stock stock) => _book[stock]!;
  @override
  MarketSnapshot get snapshot => _book;

  Stream<T> _replay<T>(T Function() read, Stream<T> stream) =>
      Stream.multi((out) {
        _listeners++;
        final sub = stream.listen(out.addSync, onDone: out.closeSync);
        out.onCancel = () {
          _listeners--;
          return sub.cancel();
        };
        out.addSync(read());
      });

  @override
  Stream<Quote> watch(Stock stock) =>
      _replay(() => latest(stock), _symbols[stock]!.stream);
  @override
  Stream<MarketSnapshot> watchMarket() => _replay(() => snapshot, _all.stream);

  Future<void> dispose() async {
    await _subscription.cancel();
    for (final controller in _symbols.values) {
      await controller.close();
    }
    await _all.close();
  }
}
