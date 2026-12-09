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
      emit((
        lists: before.lists,
        busy: true,
        error: null,
        selected: before.selected,
      ));
      try {
        final edit = (event as EditList).edit;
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
}
