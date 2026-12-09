import 'package:flutter/material.dart';

import 'package:zto_trade_clone/core/money.dart';
import 'package:zto_trade_clone/core/trend.dart';
import 'package:zto_trade_clone/core/ui.dart';

import '../../../market/domain/entity/quote.dart';

class TicketQuote extends StatelessWidget {
  const TicketQuote(this.quote, this.history, {super.key});
  final Quote quote;
  final List<int> history;

  @override
  Widget build(BuildContext context) {
    final stock = quote.stock;
    final delta = quote.price - stock.close;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.quiet,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              BadgeMark(stock, size: 42),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(stock.symbol, style: title),
                    const SizedBox(height: 3),
                    Text(
                      stock.company,
                      style: TextStyle(
                        fontSize: 12,
                        color: context.colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.show_chart_rounded, size: 20),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                flex: 6,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        Money(quote.price).formatted,
                        style: digits.copyWith(fontSize: 28, letterSpacing: -1),
                      ),
                    ),
                    const SizedBox(height: 5),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: ChangeTag(
                        '${percent(delta, stock.close)} today',
                        delta,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                flex: 5,
                child: Semantics(
                  label:
                      'Recent price trend, ${percent(quote.price - history.first, history.first)}',
                  child: SizedBox(
                    height: 55,
                    child: Trend(
                      history,
                      context.move(delta),
                      expanded: true,
                      reference: stock.close,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
