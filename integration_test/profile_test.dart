import 'dart:io';
import 'dart:ui' show FrameTiming;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:sqflite/sqflite.dart';

import 'package:zto_trade_clone/app/app.dart';
import 'package:zto_trade_clone/app/session.dart';
import 'package:zto_trade_clone/core/services/database/implementation/sqlite_database_service.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized()
    ..framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  const seconds = int.fromEnvironment('BENCH_SECONDS', defaultValue: 60);
  testWidgets('scroll ten live holdings at three tick rates', (t) async {
    final session = await Session.open(
      await SqliteDatabaseService.open(
        databaseFactory,
        location: inMemoryDatabasePath,
      ),
    );
    await session.account.reset(populate: true);
    await t.pumpWidget(TradeApp(session));
    await t.pump(const Duration(seconds: 1));
    await t.tap(find.text('Holdings').last);
    await t.pump(const Duration(seconds: 1));
    final hz = binding.platformDispatcher.views.first.display.refreshRate;
    final budget = 1000000 / hz;
    final results = <String, dynamic>{};
    for (final rate in [1, 5, 10]) {
      session.feed.configure(rate: rate);
      await t.pump(const Duration(seconds: 2));
      final frames = <FrameTiming>[];
      void collect(List<FrameTiming> batch) => frames.addAll(batch);
      final start = session.quotes.sequence;
      final clock = Stopwatch()..start();
      binding.addTimingsCallback(collect);
      var direction = -1;
      try {
        while (clock.elapsed.inSeconds < seconds) {
          await t.fling(
            find.byType(CustomScrollView),
            Offset(0, 300.0 * direction),
            800,
          );
          await t.pump(const Duration(milliseconds: 850));
          direction *= -1;
        }
      } finally {
        binding.removeTimingsCallback(collect);
        clock.stop();
      }
      expect(frames, isNotEmpty);
      int p95(Iterable<int> data) {
        final values = data.toList()..sort();
        return values[(values.length * .95).ceil() - 1];
      }

      final slow = frames
          .where(
            (f) =>
                f.buildDuration.inMicroseconds > budget ||
                f.rasterDuration.inMicroseconds > budget,
          )
          .length;
      results['${rate * 10} ticks/s'] = {
        'hz': hz,
        'frames': frames.length,
        'actualTicksPerSec':
            (session.quotes.sequence - start) *
            1000 /
            clock.elapsedMilliseconds,
        'buildP95us': p95(frames.map((f) => f.buildDuration.inMicroseconds)),
        'rasterP95us': p95(frames.map((f) => f.rasterDuration.inMicroseconds)),
        'overBudgetPercent': slow * 100 / frames.length,
        'rssBytes': ProcessInfo.currentRss,
        'subscriptions': session.quotes.listeners,
      };
      debugPrint('BENCH ${results['${rate * 10} ticks/s']}');
    }
    binding.reportData = results;
    await t.pumpWidget(const SizedBox.shrink());
    await session.dispose();
  }, timeout: const Timeout(Duration(minutes: 8)));
}
