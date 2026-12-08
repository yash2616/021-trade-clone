import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../core/ui.dart';
import '../features/holdings/presentation/holdings.dart';
import '../features/market/domain/market.dart';
import '../features/market/presentation/market_page.dart';
import '../features/trading/domain/trading.dart';
import '../features/trading/presentation/ticket.dart';
import '../features/watchlist/presentation/watchlists.dart';
import 'console.dart';
import 'session.dart';

class TradeApp extends StatelessWidget {
  const TradeApp(this.session, {super.key});
  final Session session;
  @override
  Widget build(BuildContext context) => MultiRepositoryProvider(
    providers: [
      RepositoryProvider<MarketRepository>.value(value: session.quotes),
      RepositoryProvider<AccountRepository>.value(value: session.account),
    ],
    child: MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => ListsBloc(session.lists, session.initial)),
        BlocProvider(
          create: (_) => PortfolioCubit(session.account, session.quotes),
        ),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: '021 Trade',
        theme: tradeTheme(Brightness.light),
        darkTheme: tradeTheme(Brightness.dark),
        home: Home(session),
      ),
    ),
  );
}

class Home extends StatefulWidget {
  const Home(this.session, {super.key});
  final Session session;
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  int tab = 0;
  late final AppLifecycleListener lifecycle;
  @override
  void initState() {
    super.initState();
    final feed = widget.session.feed;
    lifecycle = AppLifecycleListener(
      onStateChange: (state) =>
          feed.setActive(state == AppLifecycleState.resumed),
    );
    feed.setActive(true);
  }

  @override
  void dispose() {
    lifecycle.dispose();
    widget.session.feed.setActive(false);
    super.dispose();
  }

  void select(int i) => setState(() => tab = i);

  Future<void> _debug() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => Console(widget.session),
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final paused = widget.session.feed.paused;
    return Scaffold(
      appBar: AppBar(
        title: GestureDetector(
          onLongPress: kDebugMode ? _debug : null,
          child: Text(const ['Market', 'Watchlists', 'Holdings'][tab]),
        ),
        actions: [
          if (tab == 2)
            IconButton(
              tooltip: 'Order history',
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(builder: (_) => const HistoryPage()),
              ),
              icon: const Icon(Icons.history_rounded),
            )
          else
            Padding(
              padding: const EdgeInsets.only(right: 18),
              child: Row(
                children: [
                  Icon(
                    Icons.circle,
                    size: 8,
                    color: context.move(paused ? 0 : 1),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    paused ? 'Paused' : 'Simulated live',
                    style: TextStyle(
                      color: context.colors.onSurfaceVariant,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 660),
            child: switch (tab) {
              0 => const MarketPage(),
              1 => const Watchlists(),
              _ => Holdings(() => select(0)),
            },
          ),
        ),
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Divider(),
          NavigationBar(
            selectedIndex: tab,
            onDestinationSelected: select,
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.candlestick_chart_outlined),
                selectedIcon: Icon(Icons.candlestick_chart),
                label: 'Market',
              ),
              NavigationDestination(
                icon: Icon(Icons.bookmarks_outlined),
                selectedIcon: Icon(Icons.bookmarks),
                label: 'Watchlists',
              ),
              NavigationDestination(
                icon: Icon(Icons.pie_chart_outline),
                selectedIcon: Icon(Icons.pie_chart),
                label: 'Holdings',
              ),
            ],
          ),
        ],
      ),
    );
  }
}
