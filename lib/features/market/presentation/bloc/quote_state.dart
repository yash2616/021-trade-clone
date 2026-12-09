import 'package:equatable/equatable.dart';

import 'package:zto_trade_clone/features/market/domain/entity/quote.dart';

/// The latest quote of one stock.
final class QuoteState extends Equatable {
  const QuoteState(this.quote);
  final Quote quote;

  @override
  List<Object> get props => [quote];
}
