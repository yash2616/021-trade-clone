import 'package:zto_trade_clone/core/services/database/contract/database_service.dart';
import 'package:zto_trade_clone/features/market/domain/entity/stock.dart';

import '../../domain/entity/watchlist.dart';

Watchlist decodeWatchlist(DatabaseRow row, List<DatabaseRow> items) => (
  id: row['id'] as int,
  name: row['name'] as String,
  stocks: List.unmodifiable(
    items
        .where((item) => item['list_id'] == row['id'])
        .map((item) => Stock.tryParse('${item['symbol']}'))
        // An unknown symbol is skipped rather than failing the whole list.
        .nonNulls,
  ),
);
