import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:zto_trade_clone/core/services/analytics/contract/analytics.dart';
import 'package:zto_trade_clone/features/holdings/presentation/bloc/portfolio_cubit.dart';
import 'package:zto_trade_clone/features/holdings/presentation/screen/holdings.dart';
import 'package:zto_trade_clone/features/market/domain/repository/market_repository.dart';
import 'package:zto_trade_clone/features/market/presentation/screen/market_page.dart';
import 'package:zto_trade_clone/features/market/presentation/widgets/stock_search.dart';
import 'package:zto_trade_clone/features/trading/domain/repository/account_repository.dart';
import 'package:zto_trade_clone/features/trading/presentation/screen/history_page.dart';
import 'package:zto_trade_clone/features/watchlist/presentation/bloc/watchlists_bloc.dart';
import 'package:zto_trade_clone/features/watchlist/presentation/screen/watchlists.dart';

import '../core/brand.dart';
import '../core/ui.dart';
import '../features/watchlist/domain/usecase/edit_watchlist.dart';
import 'console.dart';
import 'session.dart';

class TradeApp extends StatelessWidget {
  const TradeApp(this.session, {super.key});
  final Session session;
  @override
  Widget build(BuildContext context) => MultiRepositoryProvider(
    providers: [
      RepositoryProvider<AnalyticsService>.value(value: session.analytics),
      RepositoryProvider<MarketRepository>.value(value: session.quotes),
      RepositoryProvider<AccountRepository>.value(value: session.account),
    ],
    child: MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => ListsBloc(
            EditWatchlist(session.lists),
            session.initial,
            session.analytics,
          ),
        ),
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
    _trackTab();
  }

  @override
  void dispose() {
    lifecycle.dispose();
    widget.session.feed.setActive(false);
    super.dispose();
  }

  void _trackTab() =>
      widget.session.analytics.track(AnalyticsEvent.screenOpened, {
        'screen': const ['market', 'watchlists', 'holdings'][tab],
      });

  void select(int i) {
    if (tab == i) return;
    setState(() => tab = i);
    _trackTab();
  }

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
        toolbarHeight: 66,
        titleSpacing: 18,
        title: GestureDetector(
          onLongPress: kDebugMode ? _debug : null,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const TradeMark(),
              const SizedBox(width: 10),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(const ['Market', 'Watchlists', 'Holdings'][tab]),
                ),
              ),
            ],
          ),
        ),
        actions: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
            decoration: BoxDecoration(
              color: context.quiet,
              borderRadius: BorderRadius.circular(30),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.circle,
                  size: 7,
                  color: paused
                      ? context.colors.onSurfaceVariant
                      : context.move(1),
                ),
                const SizedBox(width: 6),
                Text(
                  paused ? 'Paused' : 'Paper trading',
                  style: TextStyle(
                    color: context.colors.onSurfaceVariant,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          if (tab == 0)
            IconButton(
              tooltip: 'Search stocks',
              onPressed: () => searchStocks(context),
              icon: const Icon(Icons.search_rounded),
            ),
          if (tab == 2)
            IconButton(
              tooltip: 'Order history',
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(builder: (_) => const HistoryPage()),
              ),
              icon: const Icon(Icons.history_rounded),
            ),
          SizedBox(width: tab == 1 ? 18 : 6),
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
