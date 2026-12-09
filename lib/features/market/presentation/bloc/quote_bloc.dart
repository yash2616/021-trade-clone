import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:zto_trade_clone/features/market/domain/entity/quote.dart';
import 'package:zto_trade_clone/features/market/domain/entity/stock.dart';
import 'package:zto_trade_clone/features/market/domain/repository/market_repository.dart';
import 'package:zto_trade_clone/features/market/presentation/bloc/quote_event.dart';
import 'package:zto_trade_clone/features/market/presentation/bloc/quote_state.dart';

/// Live price of one stock. Each row owns one, so a tick rebuilds only the
/// rows of the stock that moved.
class QuoteBloc extends Bloc<QuoteEvent, QuoteState> {
  QuoteBloc(MarketRepository market, Stock stock)
    : super(QuoteState(market.latest(stock))) {
    on<QuoteSubscriptionRequested>(
      // The stream starts by replaying the quote this bloc already holds.
      // Bloc always lets a first emit through, so skip it here: otherwise
      // every row would rebuild once when it subscribes.
      (_, emit) => emit.onEach<Quote>(
        market.watch(stock),
        onData: (quote) {
          if (quote != state.quote) emit(QuoteState(quote));
        },
      ),
    );
  }
}
