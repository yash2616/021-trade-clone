import 'package:flutter/material.dart';

import 'package:zto_trade_clone/core/presentation/design_system/design_system.dart';
import 'package:zto_trade_clone/features/market/presentation/widgets/stock_badge.dart';
import 'package:zto_trade_clone/features/market/domain/entity/stock.dart';

Future<List<Stock>?> pickStocks(BuildContext context, List<Stock> stocks) {
  final selected = [...stocks];
  return showModalBottomSheet<List<Stock>>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (c) => StatefulBuilder(
      builder: (c, refresh) => SafeArea(
        child: SizedBox(
          height: MediaQuery.sizeOf(c).height * .82,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 12, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Edit stocks · ${selected.length}',
                        style: title,
                      ),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(c, selected),
                      child: const Text('Apply'),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  children: [
                    for (final s in Stock.values)
                      CheckboxListTile(
                        secondary: StockBadge(s),
                        title: Text(
                          s.symbol,
                          style: title.copyWith(fontSize: 15),
                        ),
                        subtitle: Text(s.company),
                        value: selected.contains(s),
                        onChanged: (v) => refresh(() {
                          if (v == true) {
                            selected.add(s);
                          } else {
                            selected.remove(s);
                          }
                        }),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
