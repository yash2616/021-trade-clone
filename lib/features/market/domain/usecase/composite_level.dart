import 'package:zto_trade_clone/features/market/domain/entity/quote.dart';

/// Equal-weight simulated basket, based at 1,000.00 points. Each normalized
/// price uses integer arithmetic and is aggregated before display rounding.
int compositeLevel(MarketSnapshot book) {
  final total = book.values.fold<int>(
    0,
    (sum, q) => sum + (q.price * 10000000 ~/ q.stock.close),
  );
  return (total + book.length * 50) ~/ (book.length * 100);
}
