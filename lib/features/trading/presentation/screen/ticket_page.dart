import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:zto_trade_clone/core/domain/quantity.dart';
import 'package:zto_trade_clone/core/presentation/format.dart';
import 'package:zto_trade_clone/core/services/analytics/contract/analytics.dart';
import 'package:zto_trade_clone/core/presentation/design_system/design_system.dart';
import 'package:zto_trade_clone/features/market/domain/entity/stock.dart';
import 'package:zto_trade_clone/features/market/domain/repository/market_repository.dart';
import 'package:zto_trade_clone/features/trading/domain/entity/order.dart';
import 'package:zto_trade_clone/features/trading/domain/entity/trade_failure.dart';
import 'package:zto_trade_clone/features/trading/domain/repository/account_repository.dart';
import 'package:zto_trade_clone/features/trading/domain/usecase/place_order.dart';
import 'package:zto_trade_clone/features/trading/domain/usecase/preview_order.dart';
import 'package:zto_trade_clone/features/trading/presentation/bloc/order_bloc.dart';
import 'package:zto_trade_clone/features/trading/presentation/bloc/order_event.dart';
import 'package:zto_trade_clone/features/trading/presentation/bloc/order_state.dart';
import 'package:zto_trade_clone/features/trading/presentation/bloc/ticket_bloc.dart';
import 'package:zto_trade_clone/features/trading/presentation/bloc/ticket_event.dart';
import 'package:zto_trade_clone/features/trading/presentation/bloc/ticket_state.dart';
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
            create: (c) => TicketBloc(
              c.read<MarketRepository>(),
              c.read<AccountRepository>(),
              stock,
              side: side,
            )..add(const TicketSubscriptionRequested()),
          ),
          BlocProvider(
            create: (c) => OrderBloc(
              c.read<PlaceOrder>(),
              analytics: c.read<AnalyticsService?>(),
            ),
          ),
        ],
        child: const TicketPage(),
      ),
    ),
  );
}

/// The order form. Each part subscribes only to the state it shows, so a
/// price tick repaints the quote and estimate, not the whole page.
class TicketPage extends StatefulWidget {
  const TicketPage({super.key});
  @override
  State<TicketPage> createState() => _TicketPageState();
}

class _TicketPageState extends State<TicketPage> {
  late final input = TextEditingController(
    text: context.read<TicketBloc>().state.input,
  );

  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final busy = context.select((OrderBloc b) => b.state is OrderSubmitting);
    return MultiBlocListener(
      listeners: [
        // Buttons such as Max buy change the quantity in the bloc; mirror
        // that into the field without disturbing what the user is typing.
        BlocListener<TicketBloc, TicketState>(
          listenWhen: (a, b) => a.input != b.input,
          listener: (_, state) {
            if (input.text != state.input) {
              input.value = TextEditingValue(
                text: state.input,
                selection: TextSelection.collapsed(offset: state.input.length),
              );
            }
          },
        ),
        BlocListener<OrderBloc, OrderState>(
          listener: (c, state) {
            if (state case OrderFilled(:final receipt)) {
              HapticFeedback.mediumImpact();
              Navigator.pushReplacement(
                c,
                MaterialPageRoute<void>(builder: (_) => ReceiptPage(receipt)),
              );
            }
          },
        ),
      ],
      child: PopScope(
        canPop: !busy,
        child: Scaffold(
          appBar: AppBar(title: const Text('Market order')),
          bottomNavigationBar: const _SubmitBar(),
          body: SafeArea(
            child: AbsorbPointer(
              absorbing: busy,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                children: [
                  const _Quote(),
                  const SizedBox(height: 18),
                  const _SidePicker(),
                  const SizedBox(height: 20),
                  const _QuantityHeader(),
                  _QuantityField(input),
                  const SizedBox(height: 16),
                  const _Estimate(),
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

void _edited(BuildContext context) =>
    context.read<OrderBloc>().add(const DismissOrderFailure());

class _Quote extends StatelessWidget {
  const _Quote();
  @override
  Widget build(BuildContext context) {
    final quote = context.select((TicketBloc b) => b.state.quote);
    return TicketQuote(
      quote,
      context.read<MarketRepository>().recent(quote.stock),
    );
  }
}

class _SidePicker extends StatelessWidget {
  const _SidePicker();
  @override
  Widget build(BuildContext context) {
    final side = context.select((TicketBloc b) => b.state.side);
    final accent = side == Side.buy
        ? context.colors.primary
        : context.colors.error;
    return SegmentedButton<Side>(
      style: ButtonStyle(
        side: WidgetStatePropertyAll(
          BorderSide(color: context.colors.outlineVariant),
        ),
        backgroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? accent.withValues(alpha: .14)
              : context.quiet,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? accent
              : context.colors.onSurfaceVariant,
        ),
      ),
      segments: const [
        ButtonSegment(value: Side.buy, label: Text('Buy')),
        ButtonSegment(value: Side.sell, label: Text('Sell')),
      ],
      selected: {side},
      onSelectionChanged: (v) {
        context.read<TicketBloc>().add(TicketSideChanged(v.single));
        _edited(context);
      },
    );
  }
}

class _QuantityHeader extends StatelessWidget {
  const _QuantityHeader();
  @override
  Widget build(BuildContext context) {
    final (side, maximum) = context.select(
      (TicketBloc b) => (b.state.side, b.state.preview.maximum),
    );
    return Row(
      children: [
        const Expanded(child: Text('Quantity', style: title)),
        TextButton(
          onPressed: maximum.isZero
              ? null
              : () {
                  context.read<TicketBloc>().add(
                    const TicketMaximumRequested(),
                  );
                  _edited(context);
                },
          child: Text(
            '${side == Side.buy ? 'Max buy' : 'Sell all'} · ${maximum.shares}',
          ),
        ),
      ],
    );
  }
}

class _QuantityField extends StatelessWidget {
  const _QuantityField(this.controller);
  final TextEditingController controller;

  static String? _problem(TicketState s) {
    final p = s.preview;
    return switch (p.failure) {
      null => null,
      TradeFailure.funds =>
        'Insufficient funds. You need ${p.shortfall.formatted} more.',
      TradeFailure.shares =>
        'You own ${p.held.shares} shares of ${s.stock.symbol}.',
      final failure => failure.message,
    };
  }

  @override
  Widget build(BuildContext context) {
    final problem = context.select((TicketBloc b) => _problem(b.state));
    final rejected = context.select(
      (OrderBloc b) => switch (b.state) {
        OrderRejected(:final failure) => failure.message,
        _ => null,
      },
    );
    final shares = context.select(
      (TicketBloc b) => b.state.preview.quantity?.shares ?? 0,
    );
    final ticket = context.read<TicketBloc>();
    return TextField(
      key: const ValueKey('quantity'),
      controller: controller,
      textAlign: TextAlign.center,
      style: digits.copyWith(fontSize: 22),
      keyboardType: TextInputType.number,
      onChanged: (value) {
        ticket.add(TicketQuantityChanged(value));
        _edited(context);
      },
      decoration: InputDecoration(
        errorText: problem ?? rejected,
        errorMaxLines: 3,
        prefixIcon: IconButton(
          tooltip: 'Decrease',
          onPressed: shares > 1
              ? () {
                  ticket.add(const TicketQuantityStepped(-1));
                  _edited(context);
                }
              : null,
          icon: const Icon(Icons.remove),
        ),
        suffixIcon: IconButton(
          tooltip: 'Increase',
          onPressed: shares < Quantity.maximum
              ? () {
                  ticket.add(const TicketQuantityStepped(1));
                  _edited(context);
                }
              : null,
          icon: const Icon(Icons.add),
        ),
      ),
    );
  }
}

class _Estimate extends StatelessWidget {
  const _Estimate();
  @override
  Widget build(BuildContext context) {
    final OrderPreview p = context.select((TicketBloc b) => b.state.preview);
    final buy = p.side == Side.buy;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: context.quiet,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          DetailRow(
            buy ? 'Available cash' : 'Shares held',
            buy ? p.balance.formatted : '${p.held.shares}',
          ),
          const Divider(),
          DetailRow(
            buy ? 'Estimated cost' : 'Estimated proceeds',
            p.quantity == null ? '—' : p.value.formatted,
          ),
          DetailRow(
            'Cash after trade',
            p.canSubmit ? p.cashAfter.formatted : '—',
          ),
        ],
      ),
    );
  }
}

class _SubmitBar extends StatelessWidget {
  const _SubmitBar();
  @override
  Widget build(BuildContext context) {
    final busy = context.select((OrderBloc b) => b.state is OrderSubmitting);
    final (stock, side, quantity, canSubmit) = context.select(
      (TicketBloc b) => (
        b.state.stock,
        b.state.side,
        b.state.preview.quantity,
        b.state.preview.canSubmit,
      ),
    );
    return OrderAction(
      buy: side == Side.buy,
      symbol: stock.symbol,
      busy: busy,
      onSubmit: busy || !canSubmit || quantity == null
          ? null
          : () {
              FocusScope.of(context).unfocus();
              context.read<OrderBloc>().add(SubmitOrder(stock, side, quantity));
            },
    );
  }
}
