import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:zto_trade_clone/core/presentation/format.dart';
import 'package:zto_trade_clone/core/trend.dart';
import 'package:zto_trade_clone/core/ui.dart';
import 'package:zto_trade_clone/features/market/domain/repository/market_repository.dart';
import 'package:zto_trade_clone/features/market/domain/usecase/composite_level.dart';

class MarketOverview extends StatelessWidget {
  const MarketOverview({super.key});
  @override
  Widget build(BuildContext context) {
    final market = context.read<MarketRepository>();
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 0),
      child: StreamBuilder(
        stream: market.watchMarket().map((_) => market.composite).distinct(),
        initialData: market.composite,
        builder: (context, snapshot) {
          final history = snapshot.requireData;
          final value = history.last;
          final quotes = market.snapshot.values;
          final up = quotes.where((q) => q.change.isPositive).length;
          final down = quotes.where((q) => q.change.sign < 0).length;
          const coral = Color(0xffffa5b5);
          return Panel(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        '021 Composite',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Tooltip(
                      triggerMode: TooltipTriggerMode.tap,
                      message: 'Simulated index of all 10 stocks, equally weighted. Previous close 1,000. Chart shows the latest 48 rounds.',
                      child: const Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 2,
                        ),
                        child: Icon(
                          Icons.info_outline_rounded,
                          color: Colors.white70,
                          size: 18,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Row(
                  children: [
                    Expanded(
                      flex: 5,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          FittedBox(
                            child: Text(
                              points(value),
                              style: digits.copyWith(
                                fontSize: 31,
                                letterSpacing: -1,
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          FittedBox(
                            child: Text(
                              '${percent(value - compositeBase, compositeBase)}  today',
                              style: digits.copyWith(
                                fontSize: 13,
                                color: value >= compositeBase ? mint : coral,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      flex: 6,
                      child: Semantics(
                        label:
                            'Recent composite trend, ${percent(value - history.first, history.first)} over ${history.length} samples',
                        child: SizedBox(
                          height: 60,
                          child: Trend(
                            history,
                            const Color(0xffb7afff),
                            expanded: true,
                            reference: compositeBase,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 15),
                const Divider(color: Color(0x30ffffff)),
                const SizedBox(height: 13),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    for (final (icon, color, label) in [
                      (Icons.north_east_rounded, mint, '$up up'),
                      (
                        Icons.remove_rounded,
                        Colors.white70,
                        '${quotes.length - up - down} flat',
                      ),
                      (Icons.south_east_rounded, coral, '$down down'),
                    ])
                      Flexible(
                        child: FittedBox(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(icon, size: 16, color: color),
                              const SizedBox(width: 5),
                              Text(
                                label,
                                style: digits.copyWith(
                                  fontSize: 13,
                                  color: color,
                                ),
                              ),
                            ],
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
    );
  }
}
