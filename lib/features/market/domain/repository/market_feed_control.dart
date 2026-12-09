import 'package:zto_trade_clone/features/market/domain/entity/market_scenario.dart';

/// Controls the source of price ticks without exposing how it is made.
abstract interface class MarketFeedControl {
  /// Ticks per stock per second.
  int get rate;
  MarketScenario get scenario;
  bool get paused;

  /// The rates the feed supports, slowest first.
  List<int> get supportedRates;

  void configure({int? rate, MarketScenario? scenario, bool? paused});

  /// Stops ticks while the app is not in the foreground.
  void setActive(bool active);
}

/// Read-only counters for the debug console and performance tests.
abstract interface class MarketDiagnostics {
  /// Ticks received since launch.
  int get ticksReceived;

  /// Open quote subscriptions. Drops when rows leave the screen.
  int get activeSubscriptions;
}
