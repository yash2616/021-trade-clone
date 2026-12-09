import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:zto_trade_clone/core/services/analytics/implementation/analytics_hub.dart';
import 'package:zto_trade_clone/features/market/domain/entity/stock.dart';
import 'package:zto_trade_clone/features/watchlist/domain/entity/watchlist.dart';
import 'package:zto_trade_clone/features/watchlist/domain/entity/watchlist_edit.dart';
import 'package:zto_trade_clone/features/watchlist/domain/repository/watchlist_repository.dart';
import 'package:zto_trade_clone/features/watchlist/domain/usecase/edit_watchlist.dart';
import 'package:zto_trade_clone/features/watchlist/presentation/bloc/watchlists_bloc.dart';
import 'package:zto_trade_clone/features/watchlist/presentation/bloc/watchlists_event.dart';

class _SlowRepository implements WatchlistRepository {
  Completer<List<Watchlist>> pending = Completer();
  @override
  Future<List<Watchlist>> read() async => const [];
  @override
  Future<List<Watchlist>> apply(Edit edit) => pending.future;
}

void main() {
  final initial = <Watchlist>[
    (id: 1, name: 'Favourites', stocks: const [Stock.tcs, Stock.infy]),
  ];

  test('a reorder is shown before storage finishes', () async {
    final repository = _SlowRepository();
    final bloc = ListsBloc(
      EditWatchlist(repository),
      initial,
      AnalyticsHub(const []),
    );
    bloc.add(const EditList(SetStocks(1, [Stock.infy, Stock.tcs])));
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.lists.single.stocks, [Stock.infy, Stock.tcs]);
    expect(bloc.state.busy, isFalse);
    repository.pending.complete([
      (id: 1, name: 'Favourites', stocks: const [Stock.infy, Stock.tcs]),
    ]);
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.lists.single.stocks, [Stock.infy, Stock.tcs]);
    await bloc.close();
  });

  test('a failed save restores the previous order and reports it', () async {
    final repository = _SlowRepository();
    final bloc = ListsBloc(
      EditWatchlist(repository),
      initial,
      AnalyticsHub(const []),
    );
    bloc.add(const EditList(SetStocks(1, [Stock.infy, Stock.tcs])));
    await Future<void>.delayed(Duration.zero);
    repository.pending.completeError(StateError('disk full'));
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.lists.single.stocks, [Stock.tcs, Stock.infy]);
    expect(bloc.state.error, isNotNull);
    await bloc.close();
  });
}
