import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';

import 'package:zto_trade_clone/core/services/analytics/implementation/analytics_hub.dart';
import 'package:zto_trade_clone/core/services/analytics/implementation/provider_adapters.dart';
import 'package:zto_trade_clone/core/services/database/implementation/sqlite_database_service.dart';

import 'app/app.dart';
import 'app/session.dart';
import 'core/ui.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const Bootstrap());
}

class Bootstrap extends StatefulWidget {
  const Bootstrap({super.key});
  @override
  State<Bootstrap> createState() => _BootstrapState();
}

class _BootstrapState extends State<Bootstrap> {
  static Future<Session> _open() async => Session.open(
    await SqliteDatabaseService.open(databaseFactory),
    analytics: AnalyticsHub([
      if (kDebugMode) ConsoleAnalyticsProvider(debugPrint),
    ]),
  );

  Future<Session> session = _open();
  @override
  void dispose() {
    session.then((s) => s.dispose(), onError: (_) {});
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: session,
    builder: (context, snapshot) {
      if (snapshot.hasData) return TradeApp(snapshot.requireData);
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: tradeTheme(Brightness.light),
        darkTheme: tradeTheme(Brightness.dark),
        home: Scaffold(
          body: snapshot.hasError
              ? Empty(
                  Icons.storage,
                  'Unable to open local storage',
                  'Your existing data has not been reset.',
                  action: FilledButton(
                    onPressed: () => setState(() => session = _open()),
                    child: const Text('Retry'),
                  ),
                )
              : const Center(child: CircularProgressIndicator()),
        ),
      );
    },
  );
}
