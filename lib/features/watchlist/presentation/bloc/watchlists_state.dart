import 'package:equatable/equatable.dart';

import 'package:zto_trade_clone/features/watchlist/domain/entity/watchlist.dart';
import 'package:zto_trade_clone/features/watchlist/domain/entity/watchlist_failure.dart';

final class WatchlistsState extends Equatable {
  WatchlistsState({
    required List<Watchlist> lists,
    required this.selectedId,
    this.creating = false,
    this.failure,
  }) : lists = List.unmodifiable(lists);

  final List<Watchlist> lists;

  /// The list on screen, or `null` when there are none.
  final int? selectedId;

  /// A new list is being saved; its id is not known yet.
  final bool creating;

  /// The last edit failed and was undone. Cleared by the next change.
  final WatchlistFailure? failure;

  Watchlist? get selected => lists.where((l) => l.id == selectedId).firstOrNull;

  @override
  List<Object?> get props => [lists, selectedId, creating, failure];
}
