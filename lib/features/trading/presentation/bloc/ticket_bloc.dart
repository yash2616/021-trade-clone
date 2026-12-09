import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:zto_trade_clone/core/domain/quantity.dart';
import 'package:zto_trade_clone/features/market/domain/entity/quote.dart';
import 'package:zto_trade_clone/features/market/domain/entity/stock.dart';
import 'package:zto_trade_clone/features/market/domain/repository/market_repository.dart';
import 'package:zto_trade_clone/features/trading/domain/entity/order.dart';
import 'package:zto_trade_clone/features/trading/domain/entity/trading_account.dart';
import 'package:zto_trade_clone/features/trading/domain/repository/account_repository.dart';
import 'package:zto_trade_clone/features/trading/domain/usecase/preview_order.dart';
import 'package:zto_trade_clone/features/trading/presentation/bloc/ticket_event.dart';
import 'package:zto_trade_clone/features/trading/presentation/bloc/ticket_state.dart';

/// The order form. Every change, whether from the user, the price or the
/// account, recomputes the domain's [OrderPreview]; widgets only render it.
class TicketBloc extends Bloc<TicketEvent, TicketState> {
  TicketBloc(
    MarketRepository market,
    AccountRepository account,
    Stock stock, {
    Side side = Side.buy,
    String input = '1',
  }) : _account = account.current,
       super(
         _build(account.current, market.latest(stock), stock, side, input),
       ) {
    on<TicketSubscriptionRequested>((_, emit) async {
      // Both streams may start by replaying what the ticket already
      // shows; only emit when the form actually changes.
      void update(TicketState next) {
        if (next != state) emit(next);
      }

      await Future.wait([
        emit.onEach<Quote>(
          market.watch(stock),
          onData: (quote) => update(_next(quote: quote)),
        ),
        emit.onEach<TradingAccount>(
          account.changes,
          onData: (next) {
            _account = next;
            update(_next());
          },
        ),
      ]);
    });
    on<TicketSideChanged>((event, emit) => emit(_next(side: event.side)));
    on<TicketQuantityChanged>((event, emit) => emit(_next(input: event.input)));
    on<TicketQuantityStepped>((event, emit) {
      final current = Quantity.tryParse(state.input)?.shares ?? 0;
      final next = (current + event.delta).clamp(1, Quantity.maximum);
      emit(_next(input: '$next'));
    });
    on<TicketMaximumRequested>((_, emit) {
      final maximum = state.preview.maximum;
      if (!maximum.isZero) emit(_next(input: '${maximum.shares}'));
    });
  }

  TradingAccount _account;

  TicketState _next({Quote? quote, Side? side, String? input}) => _build(
    _account,
    quote ?? state.quote,
    state.stock,
    side ?? state.side,
    input ?? state.input,
  );

  static TicketState _build(
    TradingAccount account,
    Quote quote,
    Stock stock,
    Side side,
    String input,
  ) => TicketState(
    stock: stock,
    side: side,
    input: input,
    quote: quote,
    preview: previewOrder(
      account: account,
      stock: stock,
      side: side,
      quantity: Quantity.tryParse(input),
      price: quote.price,
    ),
  );
}
