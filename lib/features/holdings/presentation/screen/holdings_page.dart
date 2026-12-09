import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:zto_trade_clone/core/presentation/design_system/design_system.dart';
import 'package:zto_trade_clone/features/holdings/domain/entity/portfolio_snapshot.dart';
import 'package:zto_trade_clone/features/holdings/presentation/bloc/portfolio_cubit.dart';
import 'package:zto_trade_clone/features/holdings/presentation/widgets/portfolio_summary.dart';
import 'package:zto_trade_clone/features/holdings/presentation/widgets/position_row.dart';
import 'package:zto_trade_clone/features/market/domain/entity/stock.dart';

class HoldingsPage extends StatelessWidget {
  const HoldingsPage(this.onMarket, {super.key});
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
          const SliverToBoxAdapter(child: PortfolioSummary()),
          if (stocks.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyState(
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
                      child: Text('Positions · ${stocks.length}', style: title),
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
                  PositionRow(stocks[i], key: ValueKey(stocks[i])),
            ),
          ],
        ],
      );
    },
  );
}
