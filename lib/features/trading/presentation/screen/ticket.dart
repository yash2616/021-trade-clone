import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:zto_trade_clone/core/domain/money.dart';
import 'package:zto_trade_clone/core/domain/quantity.dart';
import 'package:zto_trade_clone/core/presentation/format.dart';
import 'package:zto_trade_clone/core/services/analytics/contract/analytics.dart';
import 'package:zto_trade_clone/core/ui.dart';
import 'package:zto_trade_clone/features/market/domain/entity/stock.dart';
import 'package:zto_trade_clone/features/market/domain/repository/market_repository.dart';
import 'package:zto_trade_clone/features/market/presentation/bloc/quote_cubit.dart';
import 'package:zto_trade_clone/features/trading/domain/entity/order.dart';
import 'package:zto_trade_clone/features/trading/domain/entity/trade_failure.dart';
import 'package:zto_trade_clone/features/trading/domain/repository/account_repository.dart';
import 'package:zto_trade_clone/features/trading/domain/usecase/place_order.dart';
import 'package:zto_trade_clone/features/trading/presentation/bloc/order_bloc.dart';
import 'package:zto_trade_clone/features/trading/presentation/bloc/order_state.dart';
import 'package:zto_trade_clone/features/trading/presentation/screen/receipt_page.dart';

import '../widgets/order_action.dart';
import '../widgets/ticket_quote.dart';

void openTicket(BuildContext context, Stock stock, {Side side = Side.buy}) {
  ScaffoldMessenger.of(context).clearSnackBars();
  Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (context) => MultiBlocProvider(
        providers: [
          BlocProvider(
            create: (c) => QuoteCubit(c.read<MarketRepository>(), stock),
          ),
          BlocProvider(
            create: (c) => OrderBloc(
              PlaceOrder(
                c.read<MarketRepository>(),
                c.read<AccountRepository>(),
              ),
              analytics: c.read<AnalyticsService?>(),
            ),
          ),
        ],
        child: Ticket(stock, side),
      ),
    ),
  );
}

class Ticket extends StatefulWidget {
  const Ticket(this.stock, this.initial, {super.key});
  final Stock stock;
  final Side initial;
  @override
  State<Ticket> createState() => _TicketState();
}

class _TicketState extends State<Ticket> {
  late Side side = widget.initial;
  final input = TextEditingController(text: '1');
  String? submissionError;
  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  void update(int value) {
    input.value = TextEditingValue(
      text: '$value',
      selection: TextSelection.collapsed(offset: '$value'.length),
    );
    setState(() => submissionError = null);
  }

  @override
  Widget build(BuildContext context) {
    final stock = widget.stock;
    final account = context.read<AccountRepository>().current;
    final quote = context.watch<QuoteCubit>().state;
    final busy = context.select((OrderBloc b) => b.state.busy);
    final buy = side == Side.buy;
    final held = account.held(stock);
    final maximum = buy
        ? account.balance
              .countOf(quote.price)
              .clamp(0, Quantity.maximum - held.shares)
        : held.shares;
    final qty = Quantity.tryParse(input.text);
    final value = qty == null ? Money.zero : quote.price * qty;
    final remaining = buy ? account.balance - value : account.balance + value;
    final error = qty == null
        ? TradeFailure.quantity
        : account.validate(
            Order(
              stock: stock,
              side: side,
              quantity: qty,
              price: quote.price,
              time: quote.time,
            ),
          );
    final message = switch (error) {
      TradeFailure.funds =>
        'Insufficient funds. You need ${(-remaining).formatted} more.',
      TradeFailure.shares =>
        'You own ${held.shares} shares of ${stock.symbol}.',
      _ => error?.message ?? submissionError,
    };
    return BlocListener<OrderBloc, Execution>(
      listener: (c, state) {
        if (state.failure != null) {
          setState(() => submissionError = state.failure!.message);
        }
        if (state.receipt case final r?) {
          HapticFeedback.mediumImpact();
          Navigator.pushReplacement(
            c,
            MaterialPageRoute<void>(builder: (_) => ReceiptPage(r)),
          );
        }
      },
      child: PopScope(
        canPop: !busy,
        child: Scaffold(
          appBar: AppBar(title: const Text('Market order')),
          bottomNavigationBar: OrderAction(
            buy: buy,
            symbol: stock.symbol,
            busy: busy,
            onSubmit: busy || error != null
                ? null
                : () {
                    FocusScope.of(context).unfocus();
                    context.read<OrderBloc>().add((
                      stock: stock,
                      side: side,
                      quantity: qty!,
                    ));
                  },
          ),
          body: SafeArea(
            child: AbsorbPointer(
              absorbing: busy,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                children: [
                  TicketQuote(
                    quote,
                    context.read<MarketRepository>().recent(stock),
                  ),
                  const SizedBox(height: 18),
                  SegmentedButton<Side>(
                    style: ButtonStyle(
                      side: WidgetStatePropertyAll(
                        BorderSide(color: context.colors.outlineVariant),
                      ),
                      backgroundColor: WidgetStateProperty.resolveWith(
                        (states) => states.contains(WidgetState.selected)
                            ? (buy
                                      ? context.colors.primary
                                      : context.colors.error)
                                  .withValues(alpha: .14)
                            : context.quiet,
                      ),
                      foregroundColor: WidgetStateProperty.resolveWith(
                        (states) => states.contains(WidgetState.selected)
                            ? (buy
                                  ? context.colors.primary
                                  : context.colors.error)
                            : context.colors.onSurfaceVariant,
                      ),
                    ),
                    segments: const [
                      ButtonSegment(value: Side.buy, label: Text('Buy')),
                      ButtonSegment(value: Side.sell, label: Text('Sell')),
                    ],
                    selected: {side},
                    onSelectionChanged: (v) => setState(() {
                      side = v.single;
                      submissionError = null;
                    }),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      const Expanded(child: Text('Quantity', style: title)),
                      TextButton(
                        onPressed: maximum > 0 ? () => update(maximum) : null,
                        child: Text(
                          '${buy ? 'Max buy' : 'Sell all'} · $maximum',
                        ),
                      ),
                    ],
                  ),
                  TextField(
                    key: const ValueKey('quantity'),
                    controller: input,
                    textAlign: TextAlign.center,
                    style: digits.copyWith(fontSize: 22),
                    onChanged: (_) => setState(() => submissionError = null),
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      errorText: message,
                      errorMaxLines: 3,
                      prefixIcon: IconButton(
                        tooltip: 'Decrease',
                        onPressed: (qty?.shares ?? 0) > 1
                            ? () => update(qty!.shares - 1)
                            : null,
                        icon: const Icon(Icons.remove),
                      ),
                      suffixIcon: IconButton(
                        tooltip: 'Increase',
                        onPressed: (qty?.shares ?? 0) < Quantity.maximum
                            ? () => update((qty?.shares ?? 0) + 1)
                            : null,
                        icon: const Icon(Icons.add),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: context.quiet,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      children: [
                        Detail(
                          buy ? 'Available cash' : 'Shares held',
                          buy ? account.balance.formatted : '${held.shares}',
                        ),
                        const Divider(),
                        Detail(
                          buy ? 'Estimated cost' : 'Estimated proceeds',
                          qty == null ? '—' : value.formatted,
                        ),
                        Detail(
                          'Cash after trade',
                          error == null ? remaining.formatted : '—',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.info_outline_rounded,
                        size: 15,
                        color: context.colors.onSurfaceVariant,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'The fill uses the latest simulated price when you submit.',
                          style: TextStyle(
                            fontSize: 12,
                            color: context.colors.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
