import 'package:flutter/scheduler.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:zto_trade_clone/features/holdings/domain/entity/portfolio_snapshot.dart';
import 'package:zto_trade_clone/features/holdings/domain/usecase/project_portfolio.dart';
import 'package:zto_trade_clone/features/holdings/presentation/bloc/portfolio_event.dart';
import 'package:zto_trade_clone/features/holdings/presentation/bloc/portfolio_state.dart';
import 'package:zto_trade_clone/features/market/domain/entity/quote.dart';
import 'package:zto_trade_clone/features/market/domain/repository/market_repository.dart';
import 'package:zto_trade_clone/features/trading/domain/entity/trading_account.dart';
import 'package:zto_trade_clone/features/trading/domain/repository/account_repository.dart';

/// Live holdings, P&L and totals.
class PortfolioBloc extends Bloc<PortfolioEvent, PortfolioState> {
  PortfolioBloc(this._account, this._market)
    : super(
        PortfolioState(projectPortfolio(_account.current, _market.snapshot)),
      ) {
    on<PortfolioSubscriptionRequested>(
      (_, emit) => Future.wait<void>([
        // An order changes holdings: show it at once.
        emit.forEach<TradingAccount>(_account.changes, onData: (_) => _next()),
        // Prices can tick many times per frame: project once per frame.
        emit.onEach<MarketSnapshot>(
          _market.watchMarket(),
          onData: (book) {
            final moved = _account.current.holdings.keys.any(
              (s) => book[s]!.price != state.rows[s]?.price,
            );
            if (moved) {
              _frame ??= SchedulerBinding.instance.scheduleFrameCallback((_) {
                _frame = null;
                if (!isClosed) add(const PortfolioFrameStarted());
              });
            }
          },
        ),
      ]),
    );
    on<PortfolioFrameStarted>((_, emit) => emit(_next()));
    on<PortfolioSortSelected>((event, emit) {
      final current = state.ranking;
      emit(
        _next(
          sort: event.sort,
          descending: event.sort == current.sort
              ? !current.descending
              : event.sort != SortBy.symbol,
        ),
      );
    });
  }

  final AccountRepository _account;
  final MarketRepository _market;
  int? _frame;

  /// Order execution always reads the live book; only this projection for
  /// display is deferred to the next frame.
  PortfolioState _next({SortBy? sort, bool? descending}) => PortfolioState(
    projectPortfolio(
      _account.current,
      _market.snapshot,
      sort: sort ?? state.ranking.sort,
      descending: descending ?? state.ranking.descending,
      previous: state.snapshot,
    ),
  );

  @override
  Future<void> close() {
    if (_frame case final id?) {
      SchedulerBinding.instance.cancelFrameCallbackWithId(id);
    }
    return super.close();
  }
}
