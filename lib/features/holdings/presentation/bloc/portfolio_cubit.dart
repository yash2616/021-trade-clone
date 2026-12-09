import 'dart:async';

import 'package:flutter/scheduler.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:zto_trade_clone/features/holdings/domain/entity/portfolio_snapshot.dart';
import 'package:zto_trade_clone/features/holdings/domain/usecase/project_portfolio.dart';
import 'package:zto_trade_clone/features/market/domain/entity/quote.dart';
import 'package:zto_trade_clone/features/market/domain/repository/market_repository.dart';
import 'package:zto_trade_clone/features/trading/domain/entity/trading_account.dart';
import 'package:zto_trade_clone/features/trading/domain/repository/account_repository.dart';

class PortfolioCubit extends Cubit<PortfolioSnapshot> {
  PortfolioCubit(this.account, this.market)
    : super(projectPortfolio(account.current, market.snapshot)) {
    _account = account.changes.listen((_) => _update());
    _market = market.watchMarket().listen((book) {
      if (account.current.holdings.keys.any(
        (s) => book[s]!.price != state.rows[s]?.price,
      )) {
        // Several incoming prices may share one display frame. Only the
        // projection is deferred. Order execution always reads the live book.
        _frame ??= SchedulerBinding.instance.scheduleFrameCallback((_) {
          _frame = null;
          if (!isClosed) _update();
        });
      }
    });
  }
  int? _frame;
  final AccountRepository account;
  final MarketRepository market;
  late final StreamSubscription<TradingAccount> _account;
  late final StreamSubscription<MarketSnapshot> _market;
  void _update({SortBy? sort, bool? descending}) => emit(
    projectPortfolio(
      account.current,
      market.snapshot,
      sort: sort ?? state.ranking.sort,
      descending: descending ?? state.ranking.descending,
      previous: state,
    ),
  );
  void sort(SortBy by) => _update(
    sort: by,
    descending: by == state.ranking.sort
        ? !state.ranking.descending
        : by != SortBy.symbol,
  );
  @override
  Future<void> close() async {
    if (_frame case final id?) {
      SchedulerBinding.instance.cancelFrameCallbackWithId(id);
    }
    await _market.cancel();
    await _account.cancel();
    await super.close();
  }
}
