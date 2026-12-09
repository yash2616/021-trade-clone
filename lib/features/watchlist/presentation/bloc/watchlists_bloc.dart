import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:zto_trade_clone/core/domain/result.dart';
import 'package:zto_trade_clone/core/services/analytics/contract/analytics.dart';
import 'package:zto_trade_clone/features/watchlist/domain/entity/watchlist.dart';
import 'package:zto_trade_clone/features/watchlist/domain/entity/watchlist_edit.dart';
import 'package:zto_trade_clone/features/watchlist/domain/entity/watchlist_failure.dart';
import 'package:zto_trade_clone/features/watchlist/domain/usecase/edit_watchlist.dart';
import 'package:zto_trade_clone/features/watchlist/presentation/bloc/watchlists_event.dart';
import 'package:zto_trade_clone/features/watchlist/presentation/bloc/watchlists_state.dart';

/// Selections and edits are handled one at a time, in order.
class WatchlistsBloc extends Bloc<WatchlistsEvent, WatchlistsState> {
  WatchlistsBloc(
    EditWatchlist editWatchlist,
    List<Watchlist> initial,
    AnalyticsService analytics,
  ) : super(
        WatchlistsState(lists: initial, selectedId: initial.firstOrNull?.id),
      ) {
    // One handler for every event, so a selection made while an edit is
    // saving cannot be overwritten by that edit finishing.
    on<WatchlistsEvent>((event, emit) async {
      final WatchlistEdit edit;
      switch (event) {
        case WatchlistSelected(:final id):
          emit(WatchlistsState(lists: state.lists, selectedId: id));
          return;
        case WatchlistEdited():
          edit = event.edit;
      }
      final before = state;
      // Show the result straight away, so a dragged row stays where it was
      // dropped. Only creating a list waits, because SQLite assigns its id.
      final optimistic = applyLocally(before.lists, edit);
      emit(
        WatchlistsState(
          lists: optimistic ?? before.lists,
          selectedId: before.selectedId,
          creating: optimistic == null,
        ),
      );
      Result<List<Watchlist>, WatchlistFailure> result;
      try {
        result = await editWatchlist(edit, current: before.lists);
      } on Object catch (error, stack) {
        // A bug, not an expected failure: report it and undo the change.
        addError(error, stack);
        result = const Err(WatchlistFailure.storage);
      }
      switch (result) {
        case Ok(value: final lists):
          analytics.track(AnalyticsEvent.watchlistChanged, {
            'operation': switch (edit) {
              CreateWatchlist() => 'create',
              RenameWatchlist() => 'rename',
              DeleteWatchlist() => 'delete',
              SetWatchlistStocks() => 'membership',
            },
          });
          final created = switch (edit) {
            CreateWatchlist(:final name) =>
              lists.where((l) => l.name.sameAs(name)).firstOrNull?.id,
            _ => null,
          };
          final kept = lists.any((l) => l.id == before.selectedId)
              ? before.selectedId
              : lists.firstOrNull?.id;
          emit(WatchlistsState(lists: lists, selectedId: created ?? kept));
        case Err(:final failure):
          emit(
            WatchlistsState(
              lists: before.lists,
              selectedId: before.selectedId,
              failure: failure,
            ),
          );
      }
    }, transformer: sequential());
  }
}
