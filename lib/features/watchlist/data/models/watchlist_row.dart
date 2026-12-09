import 'package:zto_trade_clone/core/domain/result.dart';
import 'package:zto_trade_clone/core/services/database/contract/database_service.dart';
import 'package:zto_trade_clone/features/market/domain/entity/stock.dart';

import '../../domain/entity/watchlist.dart';
import '../../domain/entity/watchlist_name.dart';

/// `null` for a list whose stored name breaks the rules. Unknown symbols
/// are dropped from a list rather than failing it.
Watchlist? decodeWatchlist(DatabaseRow row, List<DatabaseRow> items) =>
    switch (WatchlistName.parse('${row['name']}')) {
      Ok(value: final name) => Watchlist(
        id: row['id'] as int,
        name: name,
        stocks: [
          ...items
              .where((item) => item['list_id'] == row['id'])
              .map((item) => Stock.tryParse('${item['symbol']}'))
              .nonNulls,
        ],
      ),
      Err() => null,
    };
