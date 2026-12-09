import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:zto_trade_clone/core/services/analytics/contract/analytics.dart';
import 'package:zto_trade_clone/features/watchlist/domain/entity/watchlist.dart';
import 'package:zto_trade_clone/features/watchlist/domain/entity/watchlist_edit.dart';
import 'package:zto_trade_clone/features/watchlist/presentation/bloc/watchlists_event.dart';
import 'package:zto_trade_clone/features/watchlist/presentation/bloc/watchlists_state.dart';

import '../../domain/usecase/edit_watchlist.dart';

class ListsBloc extends Bloc<WatchlistsEvent, ListState> {
  ListsBloc(
    EditWatchlist editWatchlist,
    List<Watchlist> initial,
    AnalyticsService analytics,
  ) : super((
        lists: initial,
        busy: false,
        error: null,
        selected: initial.firstOrNull?.id ?? 0,
      )) {
    on<WatchlistsEvent>((event, emit) async {
      final before = state;
      if (event is SelectList) {
        emit((
          lists: before.lists,
          busy: false,
          error: null,
          selected: event.id,
        ));
        return;
      }
      final edit = (event as EditList).edit;
      // Show the result straight away, so a dragged row stays where it was
      // dropped. Only creating a list waits, because SQLite assigns its id.
      final optimistic = _apply(before.lists, edit);
      emit((
        lists: optimistic ?? before.lists,
        busy: optimistic == null,
        error: null,
        selected: before.selected,
      ));
      try {
        final lists = await editWatchlist(edit);
        analytics.track(AnalyticsEvent.watchlistChanged, {
          'operation': switch (edit) {
            NameList(id: 0) => 'create',
            NameList() => 'rename',
            DeleteList() => 'delete',
            SetStocks() => 'membership',
          },
        });
        final selected = edit is NameList && edit.id == 0
            ? lists.last.id
            : lists.any((l) => l.id == before.selected)
            ? before.selected
            : lists.firstOrNull?.id ?? 0;
        emit((lists: lists, busy: false, error: null, selected: selected));
      } catch (_) {
        emit((
          lists: before.lists,
          busy: false,
          error: 'Changes could not be saved. Try again.',
          selected: before.selected,
        ));
      }
    }, transformer: sequential());
  }

  static List<Watchlist>? _apply(List<Watchlist> lists, Edit edit) =>
      switch (edit) {
        NameList(id: 0) => null,
        NameList(:final id, :final name) => [
          for (final l in lists)
            l.id == id ? (id: l.id, name: name.trim(), stocks: l.stocks) : l,
        ],
        DeleteList(:final id) => [
          for (final l in lists)
            if (l.id != id) l,
        ],
        SetStocks(:final id, :final stocks) => [
          for (final l in lists)
            l.id == id
                ? (id: l.id, name: l.name, stocks: List.unmodifiable(stocks))
                : l,
        ],
      };
}
