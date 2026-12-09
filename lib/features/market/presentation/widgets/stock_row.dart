import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:zto_trade_clone/core/presentation/format.dart';
import 'package:zto_trade_clone/core/presentation/design_system/design_system.dart';
import 'package:zto_trade_clone/features/market/domain/entity/quote.dart';
import 'package:zto_trade_clone/features/market/domain/entity/stock.dart';
import 'package:zto_trade_clone/features/market/domain/repository/market_repository.dart';
import 'package:zto_trade_clone/features/market/presentation/bloc/quote_bloc.dart';
import 'package:zto_trade_clone/features/market/presentation/bloc/quote_event.dart';
import 'package:zto_trade_clone/features/market/presentation/bloc/quote_state.dart';
import 'package:zto_trade_clone/features/market/presentation/navigation/market_navigator.dart';
import 'package:zto_trade_clone/features/market/presentation/widgets/stock_badge.dart';

class StockRow extends StatelessWidget {
  const StockRow(this.stock, {super.key, this.leading, this.trailing});
  final Stock stock;
  final Widget? leading, trailing;
  @override
  Widget build(BuildContext context) {
    final market = context.read<MarketRepository>();
    final editing = leading != null;
    return Column(
      children: [
        InkWell(
          onTap: editing
              ? null
              : () => context.read<MarketNavigator>().openStock(context, stock),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: editing ? 4 : 18,
              vertical: 12,
            ),
            child: LayoutBuilder(
              builder: (context, box) {
                final chart =
                    box.maxWidth >= 325 &&
                    !editing &&
                    MediaQuery.textScalerOf(context).scale(14) < 18;
                return Row(
                  children: [
                    if (editing)
                      leading!
                    else ...[
                      StockBadge(stock, size: 37),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      flex: chart ? 41 : 46,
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
                          const SizedBox(height: 5),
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
                    const SizedBox(width: 5),
                    Expanded(
                      flex: chart ? 59 : 54,
                      child: BlocProvider(
                        create: (_) =>
                            QuoteBloc(market, stock)
                              ..add(const QuoteSubscriptionRequested()),
                        child: BlocBuilder<QuoteBloc, QuoteState>(
                          builder: (context, state) => !chart
                              ? _Price(state.quote)
                              : Row(
                                  children: [
                                    Expanded(
                                      child: SizedBox(
                                        height: 32,
                                        child: TrendLine(
                                          [
                                            for (final p in market.recent(
                                              stock,
                                            ))
                                              p.paise,
                                          ],
                                          context.move(state.quote.change.sign),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    SizedBox(
                                      width: 119,
                                      child: _Price(state.quote),
                                    ),
                                  ],
                                ),
                        ),
                      ),
                    ),
                    ?trailing,
                  ],
                );
              },
            ),
          ),
        ),
        const Divider(indent: 18, endIndent: 18),
      ],
    );
  }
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
    duration: const Duration(milliseconds: 240),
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
    final delta = q.change;
    final tick = context.move(q.tick);
    return RepaintBoundary(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: AnimatedBuilder(
              animation: _animation,
              builder: (_, child) => DecoratedBox(
                decoration: BoxDecoration(
                  color: tick.withValues(alpha: .22 * (1 - _animation.value)),
                  borderRadius: BorderRadius.circular(5),
                ),
                child: child,
              ),
              child: Text(
                q.price.formatted,
                key: ValueKey('price-${q.stock.symbol}'),
                style: digits.copyWith(fontSize: 16, letterSpacing: -.35),
              ),
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  delta.signed,
                  style: digits.copyWith(
                    fontSize: 12,
                    color: context.move(delta.sign),
                  ),
                ),
                const SizedBox(width: 5),
                ChangeTag(delta.percentOf(q.stock.close), delta.sign),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
