import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:zto_trade_clone/core/domain/quantity.dart';
import 'package:zto_trade_clone/features/market/domain/entity/quote.dart';
import 'package:zto_trade_clone/features/market/domain/entity/stock.dart';
import 'package:zto_trade_clone/features/market/domain/repository/market_repository.dart';
import 'package:zto_trade_clone/features/trading/domain/entity/order.dart';
import 'package:zto_trade_clone/features/trading/domain/entity/trading_account.dart';
import 'package:zto_trade_clone/features/trading/domain/repository/account_repository.dart';
import 'package:zto_trade_clone/features/trading/domain/usecase/preview_order.dart';

final class TicketState extends Equatable {
  const TicketState({
    required this.stock,
    required this.side,
    required this.input,
    required this.quote,
    required this.preview,
  });

  final Stock stock;
  final Side side;

  /// Quantity exactly as typed.
  final String input;
  final Quote quote;
  final OrderPreview preview;

  @override
  List<Object> get props => [stock, side, input, quote, preview];
}

/// The order form. Recomputes the preview whenever the price, the account,
/// the side or the quantity changes; the widget only renders it.
class TicketCubit extends Cubit<TicketState> {
  TicketCubit(
    MarketRepository market,
    AccountRepository account,
    Stock stock, {
    Side side = Side.buy,
    String input = '1',
  }) : _account = account.current,
       super(
         _build(account.current, market.latest(stock), stock, side, input),
       ) {
    _quotes = market.watch(stock).listen((quote) {
      if (quote != state.quote) _emit(quote: quote);
    });
    _accounts = account.changes.listen((next) {
      _account = next;
      _emit();
    });
  }

  TradingAccount _account;
  late final StreamSubscription<Quote> _quotes;
  late final StreamSubscription<TradingAccount> _accounts;

  void selectSide(Side side) => _emit(side: side);

  void editQuantity(String input) => _emit(input: input);

  /// Adds [delta] shares, staying within 1 and [Quantity.maximum].
  void stepQuantity(int delta) {
    final current = Quantity.tryParse(state.input)?.shares ?? 0;
    final next = (current + delta).clamp(1, Quantity.maximum);
    _emit(input: '$next');
  }

  /// Max buy, or sell all.
  void fillMaximum() {
    final maximum = state.preview.maximum;
    if (!maximum.isZero) _emit(input: '${maximum.shares}');
  }

  void _emit({Quote? quote, Side? side, String? input}) {
    if (isClosed) return;
    emit(
      _build(
        _account,
        quote ?? state.quote,
        state.stock,
        side ?? state.side,
        input ?? state.input,
      ),
    );
  }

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

  @override
  Future<void> close() async {
    await _quotes.cancel();
    await _accounts.cancel();
    await super.close();
  }
}
