import 'dart:async';
import 'dart:math';

import '../domain/market.dart';

enum Scenario { normal, bull, bear, volatile, crossover }

class MockMarketFeed implements MarketFeed {
  MockMarketFeed({int seed = 21}) : _random = Random(seed);
  final Random _random;
  final _output = StreamController<({Stock stock, int price})>.broadcast(
    sync: true,
  );
  final _prices = {for (final s in Stock.values) s: s.close};
  Timer? _timer;
  int _index = 0;
  int _rate = 1;
  int get rate => _rate;
  Scenario _scenario = Scenario.normal;
  Scenario get scenario => _scenario;
  bool _active = false;
  bool _paused = false;
  bool get paused => _paused;

  @override
  Stream<({Stock stock, int price})> get ticks => _output.stream;

  void configure({int? rate, Scenario? scenario, bool? paused}) {
    _rate = rate ?? _rate;
    _paused = paused ?? _paused;
    if (scenario != null) {
      _scenario = scenario;
      _index = 0;
    }
    _restart();
  }

  @override
  void setActive(bool active) {
    _active = active;
    _restart();
  }

  void _restart() {
    _timer?.cancel();
    if (!_active || _paused) return;
    var delivered = 0;
    _timer = Timer.periodic(Duration(milliseconds: 100 ~/ _rate), (timer) {
      // Periodic timers can skip callback slots during a slow frame. Catch up
      // at most one market round, never an unbounded backlog on resume.
      final due = (timer.tick - delivered).clamp(1, Stock.values.length);
      delivered = timer.tick;
      for (var i = 0; i < due; i++) {
        _tick();
      }
    });
  }

  void _tick() {
    final s = Stock.values[_index % Stock.values.length];
    final round = _index++ ~/ Stock.values.length;
    final direction = switch (_scenario) {
      Scenario.bull => 1,
      Scenario.bear => -1,
      _ => _random.nextBool() ? 1 : -1,
    };
    final step =
        1 +
        _random.nextInt(s.close ~/ (_scenario == Scenario.volatile ? 55 : 850));
    // Alternate the two biggest per-share moves every three seconds.
    final next = _scenario == Scenario.crossover
        ? s.close +
              (s.index < 2
                  ? ((round ~/ (3 * _rate) + s.index).isEven ? 2500 : -2500)
                  : 0)
        : (_prices[s]! + direction * step).clamp(
            s.close * 8 ~/ 10,
            s.close * 12 ~/ 10,
          );
    _prices[s] = next;
    _output.add((stock: s, price: next));
  }

  @override
  void dispose() {
    _timer?.cancel();
    _output.close();
  }
}

class Quotes implements MarketRepository {
  Quotes(MarketFeed feed, {DateTime Function() now = DateTime.now}) {
    _book = Map.unmodifiable({
      for (final s in Stock.values)
        s: (
          stock: s,
          price: s.close,
          previous: s.close,
          sequence: 0,
          time: now(),
        ),
    });
    _subscription = feed.ticks.listen((tick) {
      final s = tick.stock;
      final q = (
        stock: s,
        price: tick.price,
        previous: latest(s).price,
        sequence: ++sequence,
        time: now(),
      );
      _book = Map.unmodifiable({..._book, s: q});
      _symbols[s]!.add(q);
      _all.add(_book);
    });
  }

  int sequence = 0;
  int listeners = 0;
  late MarketSnapshot _book;
  late final StreamSubscription<dynamic> _subscription;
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
        listeners++;
        final sub = stream.listen(out.addSync, onDone: out.closeSync);
        out.onCancel = () {
          listeners--;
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
