import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/money.dart';
import '../../../core/ui.dart';
import '../../market/domain/market.dart';
import '../../trading/domain/trading.dart';
import '../../trading/presentation/ticket.dart';
import '../domain/portfolio.dart';

class PortfolioCubit extends Cubit<PortfolioSnapshot> {
  PortfolioCubit(this.account, this.market)
    : super(PortfolioSnapshot.project(account.current, market.snapshot)) {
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
    PortfolioSnapshot.project(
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

class Holdings extends StatelessWidget {
  const Holdings(this.onMarket, {super.key});
  final VoidCallback onMarket;
  @override
  Widget build(
    BuildContext context,
  ) => BlocSelector<PortfolioCubit, PortfolioSnapshot, Ranking>(
    selector: (s) => s.ranking,
    builder: (c, rank) {
      final stocks = rank.symbols;
      return CustomScrollView(
        key: const PageStorageKey('holdings'),
        slivers: [
          const SliverToBoxAdapter(child: _Summary()),
          if (stocks.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Empty(
                Icons.pie_chart_outline,
                'No holdings yet',
                'Buy a stock to track your returns here.',
                action: FilledButton(
                  onPressed: onMarket,
                  child: const Text('Explore market'),
                ),
              ),
            )
          else ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Row(
                  children: [
                    Expanded(
                      child: Text('${stocks.length} held', style: title),
                    ),
                    PopupMenuButton<SortBy>(
                      onSelected: c.read<PortfolioCubit>().sort,
                      itemBuilder: (_) => [
                        for (final sort in SortBy.values)
                          PopupMenuItem(value: sort, child: Text(sort.label)),
                      ],
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        child: Text(
                          'Sort · ${rank.sort.label}',
                          style: TextStyle(
                            color: c.colors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Reverse order',
                      onPressed: () => c.read<PortfolioCubit>().sort(rank.sort),
                      icon: Icon(
                        rank.descending
                            ? Icons.arrow_downward
                            : Icons.arrow_upward,
                        size: 18,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverList.builder(
              itemCount: stocks.length,
              findChildIndexCallback: (key) {
                final index = stocks.indexOf((key as ValueKey<Stock>).value);
                return index < 0 ? null : index;
              },
              itemBuilder: (_, i) =>
                  _PositionRow(stocks[i], key: ValueKey(stocks[i])),
            ),
          ],
        ],
      );
    },
  );
}

class _Summary extends StatelessWidget {
  const _Summary();
  @override
  Widget build(
    BuildContext context,
  ) => BlocSelector<PortfolioCubit, PortfolioSnapshot, Totals>(
    selector: (s) => s.totals,
    builder: (c, t) => Padding(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 0),
      child: Column(
        children: [
          Panel(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('CURRENT VALUE', style: section),
                const SizedBox(height: 6),
                FittedBox(
                  child: Text(
                    Money(t.value).formatted,
                    style: digits.copyWith(fontSize: 30, letterSpacing: -.8),
                  ),
                ),
                const SizedBox(height: 6),
                FittedBox(
                  child: Text(
                    'P&L   ${Money(t.profit).signed}  (${percent(t.profit, t.invested)})',
                    style: digits.copyWith(
                      color: t.profit < 0 ? const Color(0xffffa79c) : mint,
                      fontSize: 15,
                    ),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 14),
                  child: Divider(color: Colors.white24),
                ),
                FittedBox(
                  child: Text(
                    'Invested   ${Money(t.invested).formatted}',
                    style: digits,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Detail('Available cash', Money(t.balance).formatted),
          const Divider(),
        ],
      ),
    ),
  );
}

class _PositionRow extends StatelessWidget {
  const _PositionRow(this.stock, {super.key});
  final Stock stock;
  @override
  Widget build(
    BuildContext context,
  ) => BlocSelector<PortfolioCubit, PortfolioSnapshot, Position?>(
    selector: (s) => s.rows[stock],
    builder: (c, row) {
      if (row == null) return const SizedBox.shrink();
      final h = row.holding;
      final color = c.move(row.profit);
      final small = digits.copyWith(
        color: c.colors.onSurfaceVariant,
        fontSize: 13,
        fontWeight: FontWeight.w400,
      );
      return InkWell(
        onTap: () => openTicket(c, stock, side: Side.sell),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: Column(
            children: [
              const Divider(),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        FittedBox(child: Text(stock.symbol, style: title)),
                        const SizedBox(height: 5),
                        FittedBox(
                          child: Text(
                            '${h.quantity} × ${Money(roundedRatio(h.cost, 1, h.quantity)).formatted} avg',
                            style: small,
                          ),
                        ),
                        const SizedBox(height: 5),
                        FittedBox(
                          child: Text(
                            'LTP  ${Money(row.price).formatted}',
                            style: small,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        FittedBox(
                          child: Text(
                            Money(row.profit).signed,
                            style: digits.copyWith(color: color, fontSize: 16),
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          percent(row.profit, h.cost),
                          style: small.copyWith(color: color),
                        ),
                        const SizedBox(height: 5),
                        FittedBox(
                          child: Text(
                            'Value  ${Money(row.value).formatted}',
                            style: small,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
            ],
          ),
        ),
      );
    },
  );
}
