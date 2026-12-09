import 'dart:async';
import 'dart:math';

import 'package:zto_trade_clone/core/domain/money.dart';
import 'package:zto_trade_clone/features/market/data/api/market_feed.dart';
import 'package:zto_trade_clone/features/market/data/models/market_tick.dart';
import 'package:zto_trade_clone/features/market/domain/entity/stock.dart';

enum Scenario { normal, bull, bear, volatile, crossover }

class MockMarketFeed implements MarketFeed {
  MockMarketFeed({int seed = 21}) : _random = Random(seed);
  final Random _random;
  final _output = StreamController<MarketTick>.broadcast(sync: true);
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
  Stream<MarketTick> get ticks => _output.stream;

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

  /// Simulate the opening trades before the first view subscribes. This
  /// runs through exactly the same quote book as normal foreground ticks.
  void simulateOpen() {
    for (var i = 0; i < 48 * Stock.values.length; i++) {
      _tick();
    }
  }

  void _tick() {
    final s = Stock.values[_index % Stock.values.length];
    final round = _index++ ~/ Stock.values.length;
    final direction = switch (_scenario) {
      Scenario.bull => 1,
      Scenario.bear => -1,
      _ => _random.nextBool() ? 1 : -1,
    };
    final close = s.close.paise;
    final step =
        1 +
        _random.nextInt(close ~/ (_scenario == Scenario.volatile ? 55 : 850));
    // Alternate the two biggest per-share moves every three seconds.
    final next = _scenario == Scenario.crossover
        ? close +
              (s.index < 2
                  ? ((round ~/ (3 * _rate) + s.index).isEven ? 2500 : -2500)
                  : 0)
        : (_prices[s]!.paise + direction * step).clamp(
            close * 8 ~/ 10,
            close * 12 ~/ 10,
          );
    _prices[s] = Money(next);
    _output.add((stock: s, price: Money(next)));
  }

  @override
  void dispose() {
    _timer?.cancel();
    _output.close();
  }
}
