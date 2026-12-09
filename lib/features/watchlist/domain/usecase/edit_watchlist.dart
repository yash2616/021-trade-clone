import '../entity/watchlist.dart';
import '../entity/watchlist_edit.dart';
import '../repository/watchlist_repository.dart';

class EditWatchlist {
  const EditWatchlist(this._repository);
  final WatchlistRepository _repository;

  Future<List<Watchlist>> call(Edit edit) {
    if (edit case NameList(:final id, :final name)) {
      final normalized = name.trim();
      if (normalized.isEmpty) throw ArgumentError.value(name, 'name');
      return _repository.apply(NameList(id, normalized));
    }
    return _repository.apply(edit);
  }
}
