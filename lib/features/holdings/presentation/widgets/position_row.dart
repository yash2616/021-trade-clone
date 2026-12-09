import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:zto_trade_clone/core/presentation/format.dart';
import 'package:zto_trade_clone/core/presentation/design_system/design_system.dart';
import 'package:zto_trade_clone/features/holdings/domain/entity/portfolio_snapshot.dart';
import 'package:zto_trade_clone/features/holdings/presentation/bloc/portfolio_bloc.dart';
import 'package:zto_trade_clone/features/holdings/presentation/bloc/portfolio_state.dart';
import 'package:zto_trade_clone/features/market/domain/entity/stock.dart';
import 'package:zto_trade_clone/features/holdings/presentation/navigation/holdings_navigator.dart';
import 'package:zto_trade_clone/features/market/presentation/widgets/stock_badge.dart';

class PositionRow extends StatelessWidget {
  const PositionRow(this.stock, {super.key});
  final Stock stock;
  @override
  Widget build(
    BuildContext context,
  ) => BlocSelector<PortfolioBloc, PortfolioState, Position?>(
    selector: (s) => s.rows[stock],
    builder: (c, row) {
      if (row == null) return const SizedBox.shrink();
      final h = row.holding;
      final color = c.move(row.profit.sign);
      final small = digits.copyWith(
        color: c.colors.onSurfaceVariant,
        fontSize: 13,
        fontWeight: FontWeight.w400,
      );
      return InkWell(
        onTap: () => c.read<HoldingsNavigator>().openPosition(c, stock),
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
                        Row(
                          children: [
                            StockBadge(stock, size: 26),
                            const SizedBox(width: 6),
                            Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  stock.symbol,
                                  style: title.copyWith(fontSize: 15),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        FittedBox(
                          child: Text(
                            '${h.quantity.shares} × ${h.averagePrice.formatted} avg',
                            style: small,
                          ),
                        ),
                        const SizedBox(height: 5),
                        FittedBox(
                          child: Text(
                            'LTP  ${row.price.formatted}',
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
                            row.profit.signed,
                            style: digits.copyWith(color: color, fontSize: 16),
                          ),
                        ),
                        const SizedBox(height: 5),
                        ChangeTag(
                          row.profit.percentOf(h.cost),
                          row.profit.sign,
                        ),
                        const SizedBox(height: 5),
                        FittedBox(
                          child: Text(
                            'Value  ${row.value.formatted}',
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
