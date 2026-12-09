import '../../domain/entity/watchlist.dart';
import '../../domain/entity/watchlist_edit.dart';
import '../../domain/repository/watchlist_repository.dart';
import '../source/local/watchlist_local_data_source.dart';

class SqlLists implements WatchlistRepository {
  const SqlLists(this._local);
  final WatchlistLocalDataSource _local;

  @override
  Future<List<Watchlist>> read() => _local.read();

  @override
  Future<List<Watchlist>> apply(Edit edit) => _local.apply(edit);
}
