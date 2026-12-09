import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';

import 'package:zto_trade_clone/core/services/analytics/implementation/analytics_hub.dart';
import 'package:zto_trade_clone/core/services/analytics/implementation/provider_adapters.dart';
import 'package:zto_trade_clone/app/database.dart';

import 'app/app.dart';
import 'app/di/app_dependencies.dart';
import 'core/presentation/design_system/design_system.dart';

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
  static Future<AppDependencies> _open() async => AppDependencies.open(
    await openAppDatabase(databaseFactory),
    analytics: AnalyticsHub([
      if (kDebugMode) ConsoleAnalyticsProvider(debugPrint),
    ]),
  );

  Future<AppDependencies> dependencies = _open();
  @override
  void dispose() {
    dependencies.then((d) => d.dispose(), onError: (_) {});
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: dependencies,
    builder: (context, snapshot) {
      if (snapshot.hasData) return TradeApp(snapshot.requireData);
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: tradeTheme(Brightness.light),
        darkTheme: tradeTheme(Brightness.dark),
        home: Scaffold(
          body: snapshot.hasError
              ? EmptyState(
                  Icons.storage,
                  'Unable to open local storage',
                  'Your existing data has not been reset.',
                  action: FilledButton(
                    onPressed: () => setState(() => dependencies = _open()),
                    child: const Text('Retry'),
                  ),
                )
              : const Center(child: CircularProgressIndicator()),
        ),
      );
    },
  );
}
