import 'package:zto_trade_clone/features/market/domain/entity/quote.dart';

/// Equal-weight simulated basket, based at 1,000.00 points and returned in
/// hundredths of a point. Each normalized price uses integer arithmetic and
/// is aggregated before display rounding.
int compositeLevel(MarketSnapshot book) {
  final total = book.values.fold<int>(
    0,
    (sum, q) => sum + (q.price.paise * 10000000 ~/ q.stock.close.paise),
  );
  return (total + book.length * 50) ~/ (book.length * 100);
}

/// The composite level at the previous close.
const compositeBase = 100000;
