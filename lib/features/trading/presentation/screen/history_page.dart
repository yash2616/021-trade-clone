import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import 'package:zto_trade_clone/core/presentation/format.dart';
import 'package:zto_trade_clone/core/presentation/design_system/design_system.dart';
import 'package:zto_trade_clone/features/market/presentation/widgets/stock_badge.dart';
import 'package:zto_trade_clone/features/trading/domain/entity/order.dart';
import 'package:zto_trade_clone/features/trading/domain/repository/account_repository.dart';
import 'package:zto_trade_clone/features/trading/presentation/screen/receipt_page.dart';

class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});
  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  late Future<List<Receipt>> history = context
      .read<AccountRepository>()
      .history();
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Order history')),
    body: SafeArea(
      child: FutureBuilder(
        future: history,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return EmptyState(
              Icons.error_outline,
              'Could not load orders',
              'Try reading your history again.',
              action: FilledButton(
                onPressed: () => setState(
                  () => history = context.read<AccountRepository>().history(),
                ),
                child: const Text('Retry'),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final orders = snapshot.requireData;
          if (orders.isEmpty) {
            return const EmptyState(
              Icons.receipt_long_outlined,
              'No orders yet',
              'Filled orders will appear here.',
            );
          }
          return ListView.separated(
            itemCount: orders.length,
            separatorBuilder: (_, _) => const Divider(),
            itemBuilder: (context, i) {
              final r = orders[i], o = r.order;
              return ListTile(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(builder: (_) => ReceiptPage(r)),
                ),
                leading: StockBadge(o.stock),
                title: Text(
                  '${o.side == Side.buy ? 'Buy' : 'Sell'} ${o.stock.symbol}',
                  style: title,
                ),
                subtitle: Text(
                  '${o.quantity.shares} × ${o.price.formatted}\n${DateFormat('d MMM, HH:mm:ss').format(o.time.toLocal())}',
                ),
                trailing: Text(o.value.formatted, style: digits),
              );
            },
          );
        },
      ),
    ),
  );
}
