import 'quote_cubit.dart';

import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/money.dart';
import '../../../core/ui.dart';
import '../../trading/presentation/ticket.dart';
import '../domain/market.dart';

class MarketPage extends StatelessWidget {
  const MarketPage({super.key});
  @override
  Widget build(BuildContext context) => ListView.builder(
    key: const PageStorageKey('market'),
    padding: const EdgeInsets.only(bottom: 20),
    itemCount: Stock.values.length + 1,
    itemBuilder: (context, i) => i == 0
        ? const _Breadth()
        : StockRow(Stock.values[i - 1], key: ValueKey(Stock.values[i - 1])),
  );
}

class _Breadth extends StatelessWidget {
  const _Breadth();
  static (int, int) count(MarketSnapshot book) => (
    book.values.where((q) => q.price > q.stock.close).length,
    book.values.where((q) => q.price < q.stock.close).length,
  );
  @override
  Widget build(BuildContext context) {
    final market = context.read<MarketRepository>();
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 0),
      child: Column(
        children: [
          StreamBuilder(
            stream: market.watchMarket().map(count).distinct(),
            initialData: count(market.snapshot),
            builder: (context, snap) {
              final (up, down) = snap.requireData;
              return Panel(
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('MARKET BREADTH', style: section),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        spacing: 8,
                        children: [
                          Text(
                            '↗ $up rising',
                            style: title.copyWith(color: mint),
                          ),
                          Text(
                            '↘ $down falling',
                            style: title.copyWith(
                              color: const Color(0xffffaca0),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        for (var i = 0; i < 10; i++)
                          Expanded(
                            child: Container(
                              height: 7,
                              margin: const EdgeInsets.symmetric(
                                horizontal: 1.5,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(3),
                                color: i < up
                                    ? mint
                                    : i >= 10 - down
                                    ? const Color(0xffff998d)
                                    : Colors.white30,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              const Expanded(child: Text('All stocks', style: title)),
              Text(
                'LTP  /  Day change',
                style: TextStyle(
                  color: context.colors.onSurfaceVariant,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Divider(),
        ],
      ),
    );
  }
}

class StockRow extends StatelessWidget {
  const StockRow(this.stock, {super.key, this.leading, this.trailing});
  final Stock stock;
  final Widget? leading, trailing;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      InkWell(
        onTap: () => openTicket(context, stock),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: leading == null ? 18 : 4,
            vertical: 15,
          ),
          child: Row(
            children: [
              if (leading != null)
                leading!
              else ...[
                BadgeMark(stock),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        stock.symbol,
                        style: title.copyWith(fontSize: 15),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      stock.company,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: context.colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: min(190, MediaQuery.sizeOf(context).width * .45),
                ),
                child: BlocProvider(
                  create: (c) => QuoteCubit(c.read<MarketRepository>(), stock),
                  child: BlocBuilder<QuoteCubit, Quote>(
                    builder: (c, q) => _Price(q),
                  ),
                ),
              ),
              ?trailing,
            ],
          ),
        ),
      ),
      const Divider(indent: 18, endIndent: 18),
    ],
  );
}

class _Price extends StatefulWidget {
  const _Price(this.quote);
  final Quote quote;
  @override
  State<_Price> createState() => _PriceState();
}

class _PriceState extends State<_Price> with SingleTickerProviderStateMixin {
  late final _animation = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
    value: 1,
  );
  @override
  void didUpdateWidget(_Price oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.quote.price != oldWidget.quote.price &&
        !MediaQuery.disableAnimationsOf(context)) {
      _animation.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = widget.quote;
    final delta = q.price - q.stock.close;
    final tick = context.move(q.price - q.previous);
    return RepaintBoundary(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            AnimatedBuilder(
              animation: _animation,
              builder: (_, child) => DecoratedBox(
                decoration: BoxDecoration(
                  color: tick.withValues(alpha: .24 * (1 - _animation.value)),
                  borderRadius: BorderRadius.circular(5),
                ),
                child: child,
              ),
              child: Text(
                Money(q.price).formatted,
                key: ValueKey('price-${q.stock.symbol}'),
                style: digits.copyWith(fontSize: 16),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${Money(delta).signed}  (${percent(delta, q.stock.close)})',
              style: digits.copyWith(fontSize: 12, color: context.move(delta)),
            ),
          ],
        ),
      ),
    );
  }
}
