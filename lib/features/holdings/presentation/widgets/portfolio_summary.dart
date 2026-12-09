import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:zto_trade_clone/core/domain/money.dart';
import 'package:zto_trade_clone/core/presentation/format.dart';
import 'package:zto_trade_clone/core/presentation/design_system/design_system.dart';

import '../../domain/entity/portfolio_snapshot.dart';
import '../bloc/portfolio_bloc.dart';
import '../bloc/portfolio_state.dart';

class PortfolioSummary extends StatelessWidget {
  const PortfolioSummary({super.key});

  @override
  Widget build(
    BuildContext context,
  ) => BlocSelector<PortfolioBloc, PortfolioState, Totals>(
    selector: (state) => state.totals,
    builder: (context, totals) {
      final change = totals.profit;
      final color = change.sign == 0
          ? Colors.white70
          : change.isPositive
          ? mint
          : const Color(0xffffa5b5);
      final allocated = totals.value + totals.balance;
      final fraction = allocated.isPositive
          ? totals.value.paise / allocated.paise
          : 0.0;
      return Padding(
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 12),
        child: Panel(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Holdings value',
                      style: TextStyle(color: Colors.white70, fontSize: 14),
                    ),
                  ),
                  Icon(
                    Icons.donut_small_rounded,
                    color: Colors.white.withValues(alpha: .7),
                    size: 21,
                  ),
                ],
              ),
              const SizedBox(height: 5),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  totals.value.formatted,
                  style: digits.copyWith(fontSize: 34, letterSpacing: -1.3),
                ),
              ),
              const SizedBox(height: 8),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '${change.signed}  (${change.percentOf(totals.invested)})  unrealized',
                  style: digits.copyWith(fontSize: 13, color: color),
                ),
              ),
              const SizedBox(height: 20),
              Semantics(
                label:
                    '${(fraction * 100).round()} percent of portfolio value in stocks',
                child: ExcludeSemantics(
                  child: Container(
                    height: 5,
                    clipBehavior: Clip.hardEdge,
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(5),
                    ),
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: fraction,
                      heightFactor: 1,
                      child: const ColoredBox(color: Color(0xffb9adff)),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 11),
              Row(
                children: [
                  Expanded(child: _Amount('Invested cost', totals.invested)),
                  const SizedBox(width: 18),
                  Expanded(child: _Amount('Available cash', totals.balance)),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _Amount extends StatelessWidget {
  const _Amount(this.label, this.amount);
  final String label;
  final Money amount;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
      const SizedBox(height: 4),
      FittedBox(
        child: Text(amount.formatted, style: digits.copyWith(fontSize: 15)),
      ),
    ],
  );
}
