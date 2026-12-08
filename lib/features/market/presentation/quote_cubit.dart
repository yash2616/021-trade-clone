import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/market.dart';

class QuoteCubit extends Cubit<Quote> {
  QuoteCubit(MarketRepository market, Stock stock)
    : super(market.latest(stock)) {
    _sub = market.watch(stock).listen((quote) {
      if (quote != state) emit(quote);
    });
  }
  late final StreamSubscription<Quote> _sub;
  @override
  Future<void> close() async {
    await _sub.cancel();
    await super.close();
  }
}
