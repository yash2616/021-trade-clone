import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:zto_trade_clone/core/presentation/design_system/design_system.dart';
import 'package:zto_trade_clone/features/market/domain/entity/stock.dart';
import 'package:zto_trade_clone/features/market/presentation/navigation/market_navigator.dart';
import 'package:zto_trade_clone/features/market/presentation/widgets/stock_badge.dart';

Future<void> searchStocks(BuildContext context) async {
  var search = '';
  final result = await showModalBottomSheet<Stock>(
    context: context,
    showDragHandle: true,
    useSafeArea: true,
    isScrollControlled: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, refresh) {
        final stocks = Stock.values
            .where(
              (s) => '${s.symbol} ${s.company}'.toLowerCase().contains(search),
            )
            .toList();
        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
          child: SizedBox(
            height: MediaQuery.sizeOf(ctx).height * .63,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: TextField(
                    autofocus: true,
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.search),
                      hintText: 'Search symbol or company',
                    ),
                    onChanged: (v) =>
                        refresh(() => search = v.trim().toLowerCase()),
                  ),
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: stocks.isEmpty
                      ? const EmptyState(
                          Icons.search_off,
                          'No stocks found',
                          'Try a symbol or company name.',
                        )
                      : ListView.builder(
                          itemCount: stocks.length,
                          itemBuilder: (_, i) {
                            final s = stocks[i];
                            return ListTile(
                              leading: StockBadge(s),
                              title: Text(s.symbol, style: title),
                              subtitle: Text(s.company),
                              trailing: const Icon(Icons.arrow_outward),
                              onTap: () => Navigator.pop(ctx, s),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
  if (result != null && context.mounted) {
    context.read<MarketNavigator>().openStock(context, result);
  }
}
