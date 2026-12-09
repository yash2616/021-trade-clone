import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

import 'package:zto_trade_clone/app/app.dart';
import 'package:zto_trade_clone/app/session.dart';
import 'package:zto_trade_clone/core/domain/quantity.dart';
import 'package:zto_trade_clone/core/services/database/implementation/sqlite_database_service.dart';
import 'package:zto_trade_clone/features/market/domain/entity/stock.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  const demo = bool.fromEnvironment('WALKTHROUGH');
  testWidgets(
    'native storage, watchlists, buys, partial and full sells, restart',
    (t) async {
      // Own test input so the system IME cannot restore stale text after Done.
      t.testTextInput.register();
      addTearDown(t.testTextInput.unregister);
      final file = path.join(await getDatabasesPath(), 'walkthrough-test.db');
      await deleteDatabase(file);
      var session = await Session.open(
        await SqliteDatabaseService.open(databaseFactory, location: file),
      );
      Future<void> pause([int seconds = 2]) async {
        await t.pump(Duration(milliseconds: demo ? seconds * 1000 : 550));
      }

      Future<void> tap(Finder finder, [int seconds = 2]) async {
        await t.ensureVisible(finder);
        await t.pump(const Duration(milliseconds: 100));
        await t.tap(finder);
        await pause(seconds);
      }

      Future<void> nav(String label) => tap(find.text(label).last);
      Future<void> shot(String name) async {
        if (demo) {
          debugPrint('CAPTURE_$name');
          await pause(2);
        }
      }

      final field = find.byKey(const ValueKey('quantity'));
      final submit = find.byKey(const ValueKey('submit'));
      Future<void> quantity(String q) async {
        await t.tap(field);
        await t.pump(const Duration(milliseconds: 150));
        await t.enterText(field, q);
        await t.pump();
        expect(t.widget<TextField>(field).controller!.text, q);
        await t.testTextInput.receiveAction(TextInputAction.done);
        await pause();
      }

      Future<void> fill() async {
        expect(
          t.widget<FilledButton>(submit).onPressed,
          isNotNull,
          reason: t
              .widgetList<Text>(find.byType(Text))
              .map((w) => w.data)
              .join(' | '),
        );
        await tap(submit);
        final confirmation = find.text('Order filled');
        for (var i = 0; i < 30 && confirmation.evaluate().isEmpty; i++) {
          await t.pump(const Duration(milliseconds: 100));
        }
        expect(
          confirmation,
          findsOneWidget,
          reason: t
              .widgetList<Text>(find.byType(Text))
              .map((w) => w.data)
              .join(' | '),
        );
      }

      Future<void> trade(String symbol, String qty) async {
        await tap(find.text(symbol).first);
        await quantity(qty);
        await fill();
        await tap(find.text('Done'));
      }

      Future<void> launch() async {
        await t.pumpWidget(TradeApp(session));
        await pause();
      }

      Future<void> close() async {
        await t.pumpWidget(const SizedBox.shrink());
        await t.pump();
        await session.dispose();
      }

      await launch();
      await shot('market');
      await tap(find.text('Gainers'));
      await tap(find.text('All stocks'));
      await tap(find.byTooltip('Search stocks'));
      await t.enterText(find.byType(TextField), 'Infosys');
      await pause();
      await tap(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text('INFY'),
        ),
      );
      expect(find.text('Market order'), findsOneWidget);
      expect(find.text('Infosys'), findsOneWidget);
      await tap(find.byTooltip('Back'));
      await t.fling(find.byType(Scrollable).first, const Offset(0, -330), 800);
      await pause();
      await nav('Watchlists');
      await tap(find.byTooltip('New watchlist'));
      await t.enterText(find.byType(TextField), 'Core picks');
      await pause();
      await tap(find.text('Save'));
      await tap(find.byType(PopupMenuButton<String>));
      await tap(find.text('Rename'));
      await t.enterText(find.byType(TextField), 'Long term');
      await pause();
      await tap(find.text('Save'));
      expect(find.text('Long term'), findsOneWidget);
      await tap(find.text('Add stocks'));
      for (final symbol in ['RELIANCE', 'TCS', 'INFY', 'HDFCBANK', 'ITC']) {
        await tap(find.text(symbol));
      }
      await tap(find.text('Apply'));
      await tap(find.text('Edit'));
      await t.timedDrag(
        find.byIcon(Icons.drag_indicator).first,
        const Offset(0, 105),
        const Duration(milliseconds: 750),
      );
      await pause();
      await tap(find.byTooltip('Remove INFY'));
      await tap(find.text('Done'));
      await pause(4);
      await shot('watchlists');
      final saved = (await session.lists.read()).last;
      expect(saved.stocks, [Stock.tcs, Stock.reliance, Stock.hdfc, Stock.itc]);
      await tap(find.text('RELIANCE'));
      await quantity('99999');
      expect(t.widget<FilledButton>(submit).onPressed, isNull);
      await quantity('10');
      await shot('ticket');
      await fill();
      await shot('receipt');
      await tap(find.text('Done'));
      await trade('RELIANCE', '5');
      await trade('TCS', '8');
      await nav('Holdings');
      await shot('holdings');
      expect(session.account.current.held(Stock.reliance), Quantity(15));
      await tap(find.text('Sort · P&L'));
      await tap(find.text('Symbol'));
      await tap(find.byTooltip('Reverse order'));
      await tap(find.text('RELIANCE'));
      await quantity('16');
      expect(t.widget<FilledButton>(submit).onPressed, isNull);
      await quantity('5');
      await fill();
      await tap(find.text('Done'));
      expect(session.account.current.held(Stock.reliance), Quantity(10));
      await tap(find.text('TCS'));
      await tap(find.textContaining('Sell all'));
      await fill();
      await tap(find.text('Done'));
      expect(session.account.current.held(Stock.tcs), Quantity.zero);
      await tap(find.byTooltip('Order history'));
      await shot('history');
      final before = session.account.current;
      await close();
      session = await Session.open(
        await SqliteDatabaseService.open(databaseFactory, location: file),
      );
      await launch();
      await nav('Holdings');
      expect(session.account.current.balance, before.balance);
      expect(session.account.current.holdings, before.holdings);
      expect(await session.account.history(), hasLength(5));
      expect(session.initial.last.stocks, saved.stocks);
      await nav('Watchlists');
      await tap(find.text('Long term'));
      expect(find.text('RELIANCE'), findsOneWidget);
      await tap(find.text('Favourites'));
      await tap(find.byType(PopupMenuButton<String>));
      await tap(find.text('Delete'));
      await tap(find.text('Delete'));
      expect((await session.lists.read()).single.name, 'Long term');
      await nav('Holdings');
      if (demo) {
        await t.longPress(find.text('Holdings').first);
        await pause();
        await tap(find.text('5×'), 3);
        await tap(find.text('High volatility'), 3);
        await tap(find.text('10×'), 3);
        await tap(find.text('Populate all holdings'));
        await tap(find.text('Replace'));
        await tap(find.text('P&L crossover'));
        await tap(find.byIcon(Icons.close), 8);
        await t.fling(
          find.byType(Scrollable).first,
          const Offset(0, -440),
          600,
        );
        await pause(3);
        await nav('Market');
        await pause(5);
        await t.fling(find.byType(Scrollable).first, const Offset(0, 330), 700);
        await pause(5);
        debugPrint('CAPTURE_end');
        await pause(2);
      }
      await close();
      await deleteDatabase(file);
    },
    timeout: const Timeout(Duration(minutes: 6)),
  );
}
