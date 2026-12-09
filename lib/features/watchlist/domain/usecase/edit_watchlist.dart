import 'package:zto_trade_clone/core/domain/result.dart';

import '../entity/watchlist.dart';
import '../entity/watchlist_edit.dart';
import '../entity/watchlist_failure.dart';
import '../entity/watchlist_name.dart';
import '../repository/watchlist_repository.dart';

/// Checks a typed name against the rules and the other lists. Used by the
/// name dialog to show errors as the user types.
Result<WatchlistName, WatchlistFailure> checkWatchlistName(
  String raw,
  List<Watchlist> lists, {
  int? renaming,
}) => switch (WatchlistName.parse(raw)) {
  Ok(value: final name)
      when lists.any((l) => l.id != renaming && l.name.sameAs(name)) =>
    const Err(WatchlistFailure.duplicateName),
  final result => result,
};

/// What [edit] does to [lists], or `null` if only storage can tell (a new
/// list needs its id). Lets the UI show a change before it is saved.
List<Watchlist>? applyLocally(List<Watchlist> lists, WatchlistEdit edit) =>
    switch (edit) {
      CreateWatchlist() => null,
      RenameWatchlist(:final id, :final name) => [
        for (final l in lists) l.id == id ? l.copyWith(name: name) : l,
      ],
      DeleteWatchlist(:final id) => [
        for (final l in lists)
          if (l.id != id) l,
      ],
      SetWatchlistStocks(:final id, :final stocks) => [
        for (final l in lists) l.id == id ? l.copyWith(stocks: stocks) : l,
      ],
    };

class EditWatchlist {
  const EditWatchlist(this._repository);
  final WatchlistRepository _repository;

  /// Rejects a name already used by another of [current] before touching
  /// storage; the database's UNIQUE constraint is the final guard.
  Future<Result<List<Watchlist>, WatchlistFailure>> call(
    WatchlistEdit edit, {
    required List<Watchlist> current,
  }) async {
    final name = switch (edit) {
      CreateWatchlist(:final name) => (name, null),
      RenameWatchlist(:final id, :final name) => (name, id),
      _ => null,
    };
    if (name case (final name, final renaming)) {
      if (checkWatchlistName(name.value, current, renaming: renaming) case Err(
        :final failure,
      )) {
        return Err(failure);
      }
    }
    return _repository.apply(edit);
  }
}
