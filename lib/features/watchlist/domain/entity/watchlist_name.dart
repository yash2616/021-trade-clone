import 'package:zto_trade_clone/core/domain/result.dart';

import 'watchlist_failure.dart';

/// A trimmed, non-empty name of at most [maxLength] characters. Names are
/// compared without regard to case, as the database does.
extension type const WatchlistName._(String value) implements Object {
  static const maxLength = 30;

  static Result<WatchlistName, WatchlistFailure> parse(String raw) {
    final name = raw.trim();
    if (name.isEmpty) return const Err(WatchlistFailure.emptyName);
    if (name.length > maxLength) return const Err(WatchlistFailure.nameTooLong);
    return Ok(WatchlistName._(name));
  }

  bool sameAs(WatchlistName other) =>
      value.toLowerCase() == other.value.toLowerCase();
}
