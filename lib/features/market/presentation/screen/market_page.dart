import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:zto_trade_clone/core/presentation/design_system/design_system.dart';
import 'package:zto_trade_clone/features/market/domain/entity/quote.dart';
import 'package:zto_trade_clone/features/market/domain/entity/stock.dart';
import 'package:zto_trade_clone/features/market/domain/repository/market_repository.dart';
import 'package:zto_trade_clone/features/market/presentation/widgets/market_overview.dart';
import 'package:zto_trade_clone/features/market/presentation/widgets/stock_row.dart';

enum _Filter {
  all('All stocks'),
  up('Gainers'),
  down('Losers');

  const _Filter(this.label);
  final String label;
}

class MarketPage extends StatefulWidget {
  const MarketPage({super.key});
  @override
  State<MarketPage> createState() => _MarketPageState();
}

class _MarketPageState extends State<MarketPage> {
  _Filter filter = _Filter.all;
  int _membership(MarketSnapshot quotes) {
    var mask = 0;
    for (final s in Stock.values) {
      final delta = quotes[s]!.change.sign;
      if (filter == _Filter.all ||
          (filter == _Filter.up ? delta > 0 : delta < 0)) {
        mask |= 1 << s.index;
      }
    }
    return mask;
  }

  @override
  Widget build(BuildContext context) {
    final market = context.read<MarketRepository>();
    return CustomScrollView(
      key: const PageStorageKey('market'),
      slivers: [
        const SliverToBoxAdapter(child: MarketOverview()),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 6),
            child: Row(
              children: [
                for (final f in _Filter.values)
                  Expanded(
                    child: Semantics(
                      selected: f == filter,
                      child: InkWell(
                        onTap: () => setState(() => filter = f),
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          height: 44,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: f == filter
                                ? context.colors.primary.withValues(alpha: .1)
                                : null,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              f.label,
                              style: TextStyle(
                                fontSize: 14,
                                color: f == filter
                                    ? context.colors.primary
                                    : context.colors.onSurfaceVariant,
                                fontWeight: f == filter
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        StreamBuilder<int>(
          key: ValueKey(filter),
          stream: filter == _Filter.all
              ? null
              : market.watchMarket().map(_membership).distinct(),
          initialData: _membership(market.snapshot),
          builder: (context, snapshot) {
            final stocks = Stock.values
                .where((s) => snapshot.requireData & (1 << s.index) != 0)
                .toList();
            if (stocks.isEmpty) {
              return SliverToBoxAdapter(
                child: EmptyState(
                  Icons.equalizer_rounded,
                  'No ${filter.label.toLowerCase()} yet',
                  'This view updates automatically as prices change.',
                ),
              );
            }
            return SliverList.builder(
              itemCount: stocks.length,
              itemBuilder: (_, i) =>
                  StockRow(stocks[i], key: ValueKey(stocks[i])),
              findChildIndexCallback: (key) {
                final i = stocks.indexOf((key as ValueKey<Stock>).value);
                return i < 0 ? null : i;
              },
            );
          },
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 20)),
      ],
    );
  }
}
