import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'package:zto_trade_clone/core/money.dart';
import 'package:zto_trade_clone/core/ui.dart';
import 'package:zto_trade_clone/features/trading/domain/entity/order.dart';

class ReceiptPage extends StatelessWidget {
  const ReceiptPage(this.receipt, {super.key});
  final Receipt receipt;
  @override
  Widget build(BuildContext context) {
    final o = receipt.order;
    return Scaffold(
      appBar: AppBar(title: const Text('Order receipt')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(22),
          children: [
            Center(
              child: Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: context.move(1).withValues(alpha: .12),
                ),
                child: Icon(
                  Icons.check_rounded,
                  color: context.move(1),
                  size: 37,
                ),
              ),
            ),

            const SizedBox(height: 12),
            const Text(
              'Order filled',
              style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              '${o.side == Side.buy ? 'Bought' : 'Sold'} ${o.quantity} × ${o.stock.symbol}',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 28),
            Panel(
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text('EXECUTED VALUE', style: section),
                      ),
                      Icon(
                        o.side == Side.buy
                            ? Icons.south_west_rounded
                            : Icons.north_east_rounded,
                        size: 18,
                        color: mint,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  FittedBox(
                    child: Text(
                      Money(o.quantity * o.price).formatted,
                      style: digits.copyWith(fontSize: 30),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Detail('Order ID', '#${receipt.id}'),
            Detail('Fill price', Money(o.price).formatted),
            Detail('Quantity', '${o.quantity}'),
            Detail('Cash after trade', Money(receipt.balance).formatted),
            Detail(
              'Filled at',
              DateFormat('d MMM y, HH:mm:ss').format(o.time.toLocal()),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Done'),
            ),
          ],
        ),
      ),
    );
  }
}
