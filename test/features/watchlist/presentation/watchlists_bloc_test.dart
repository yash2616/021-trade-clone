import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:zto_trade_clone/core/domain/result.dart';
import 'package:zto_trade_clone/core/services/analytics/implementation/analytics_hub.dart';
import 'package:zto_trade_clone/features/market/domain/entity/stock.dart';
import 'package:zto_trade_clone/features/watchlist/domain/entity/watchlist.dart';
import 'package:zto_trade_clone/features/watchlist/domain/entity/watchlist_edit.dart';
import 'package:zto_trade_clone/features/watchlist/domain/entity/watchlist_failure.dart';
import 'package:zto_trade_clone/features/watchlist/domain/entity/watchlist_name.dart';
import 'package:zto_trade_clone/features/watchlist/domain/repository/watchlist_repository.dart';
import 'package:zto_trade_clone/features/watchlist/domain/usecase/edit_watchlist.dart';
import 'package:zto_trade_clone/features/watchlist/presentation/bloc/watchlists_bloc.dart';
import 'package:zto_trade_clone/features/watchlist/presentation/bloc/watchlists_event.dart';

class _SlowRepository implements WatchlistRepository {
  Completer<Result<List<Watchlist>, WatchlistFailure>> pending = Completer();
  int calls = 0;
  @override
  Future<List<Watchlist>> read() async => const [];
  @override
  Future<Result<List<Watchlist>, WatchlistFailure>> apply(WatchlistEdit edit) {
    calls++;
    return pending.future;
  }
}

WatchlistName _name(String raw) =>
    (WatchlistName.parse(raw) as Ok<WatchlistName, WatchlistFailure>).value;

void main() {
  final initial = [
    Watchlist(
      id: 1,
      name: _name('Favourites'),
      stocks: const [Stock.tcs, Stock.infy],
    ),
  ];
  WatchlistsBloc bloc(WatchlistRepository repository) => WatchlistsBloc(
    EditWatchlist(repository),
    initial,
    AnalyticsHub(const []),
  );

  test('a reorder is shown before storage finishes', () async {
    final repository = _SlowRepository();
    final lists = bloc(repository);
    lists.add(
      const WatchlistEdited(SetWatchlistStocks(1, [Stock.infy, Stock.tcs])),
    );
    await pumpEventQueue();
    expect(lists.state.selected!.stocks, [Stock.infy, Stock.tcs]);
    expect(lists.state.creating, isFalse);
    repository.pending.complete(
      Ok([
        initial.single.copyWith(stocks: const [Stock.infy, Stock.tcs]),
      ]),
    );
    await pumpEventQueue();
    expect(lists.state.selected!.stocks, [Stock.infy, Stock.tcs]);
    await lists.close();
  });

  test('a failed save restores the previous order and reports it', () async {
    final repository = _SlowRepository();
    final lists = bloc(repository);
    lists.add(
      const WatchlistEdited(SetWatchlistStocks(1, [Stock.infy, Stock.tcs])),
    );
    await pumpEventQueue();
    repository.pending.complete(const Err(WatchlistFailure.storage));
    await pumpEventQueue();
    expect(lists.state.selected!.stocks, [Stock.tcs, Stock.infy]);
    expect(lists.state.failure, WatchlistFailure.storage);
    await lists.close();
  });

  test('a duplicate name is rejected before reaching storage', () async {
    final repository = _SlowRepository();
    final lists = bloc(repository);
    lists.add(WatchlistEdited(CreateWatchlist(_name('  favourites '))));
    await pumpEventQueue();
    expect(repository.calls, 0);
    expect(lists.state.failure, WatchlistFailure.duplicateName);
    expect(lists.state.lists, initial);
    await lists.close();
  });

  test('names are trimmed, required and limited to 30 characters', () {
    expect(_name('  Long term ').value, 'Long term');
    expect(
      WatchlistName.parse('   '),
      isA<Err<WatchlistName, WatchlistFailure>>(),
    );
    expect(
      (WatchlistName.parse(
        'x' * 31,
      ) as Err<WatchlistName, WatchlistFailure>).failure,
      WatchlistFailure.nameTooLong,
    );
    expect(
      checkWatchlistName('FAVOURITES', initial, renaming: 1),
      isA<Ok<WatchlistName, WatchlistFailure>>(),
    );
  });

  test('a stock appears at most once in a list', () {
    final list = initial.single.copyWith(
      stocks: const [Stock.tcs, Stock.infy, Stock.tcs],
    );
    expect(list.stocks, [Stock.tcs, Stock.infy]);
  });
}
