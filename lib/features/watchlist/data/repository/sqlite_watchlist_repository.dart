import 'package:zto_trade_clone/core/domain/result.dart';
import 'package:zto_trade_clone/core/services/database/contract/database_service.dart';

import '../../domain/entity/watchlist.dart';
import '../../domain/entity/watchlist_edit.dart';
import '../../domain/entity/watchlist_failure.dart';
import '../../domain/repository/watchlist_repository.dart';
import '../source/local/watchlist_local_data_source.dart';

class SqliteWatchlistRepository implements WatchlistRepository {
  const SqliteWatchlistRepository(this._local);
  final WatchlistLocalDataSource _local;

  @override
  Future<List<Watchlist>> read() => _local.read();

  @override
  Future<Result<List<Watchlist>, WatchlistFailure>> apply(
    WatchlistEdit edit,
  ) async {
    try {
      return Ok(await _local.apply(edit));
    } on DatabaseFailure catch (failure) {
      return Err(
        failure.uniqueViolation &&
                (edit is CreateWatchlist || edit is RenameWatchlist)
            ? WatchlistFailure.duplicateName
            : WatchlistFailure.storage,
      );
    }
  }
}
