import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../core/money.dart';
import '../../../core/ui.dart';
import '../../market/domain/market.dart';
import '../../market/presentation/quote_cubit.dart';
import '../domain/trading.dart';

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
            ),
          ),
        ],
        child: Ticket(stock, side),
      ),
    ),
  );
}

typedef Submit = ({Stock stock, Side side, int quantity});
typedef Execution = ({bool busy, TradeFailure? failure, Receipt? receipt});

class OrderBloc extends Bloc<Submit, Execution> {
  OrderBloc(PlaceOrder place)
    : super((busy: false, failure: null, receipt: null)) {
    on<Submit>((request, emit) async {
      if (state.receipt != null) return;
      emit((busy: true, failure: null, receipt: null));
      try {
        final receipt = await place(
          request.stock,
          request.side,
          request.quantity,
        );
        emit((busy: false, failure: null, receipt: receipt));
      } on TradeFailure catch (e) {
        emit((busy: false, failure: e, receipt: null));
      } catch (_) {
        emit((busy: false, failure: TradeFailure.storage, receipt: null));
      }
    }, transformer: droppable());
  }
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
        ? (account.balance ~/ quote.price).clamp(0, maxQuantity - held)
        : held;
    final qty = parseQuantity(input.text);
    final value = (qty ?? 0) * quote.price;
    final remaining = account.balance + (buy ? -value : value);
    final error = qty == null
        ? TradeFailure.quantity
        : account.validate((
            stock: stock,
            side: side,
            quantity: qty,
            price: quote.price,
            time: quote.time,
          ));
    final message = switch (error) {
      TradeFailure.funds =>
        'Insufficient funds. You need ${Money(-remaining).formatted} more.',
      TradeFailure.shares => 'You own $held shares of ${stock.symbol}.',
      _ => error?.message ?? submissionError,
    };
    final delta = quote.price - stock.close;
    final verb = buy ? 'Buy' : 'Sell';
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
          body: SafeArea(
            child: AbsorbPointer(
              absorbing: busy,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                children: [
                  Row(
                    children: [
                      BadgeMark(stock),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(stock.symbol, style: title),
                            Text(stock.company),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Wrap(
                    spacing: 12,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        Money(quote.price).formatted,
                        style: digits.copyWith(
                          fontSize: 30,
                          letterSpacing: -.8,
                        ),
                      ),
                      Text(
                        percent(delta, stock.close),
                        style: digits.copyWith(color: context.move(delta)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  SegmentedButton<Side>(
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
                        onPressed: (qty ?? 0) > 1
                            ? () => update(qty! - 1)
                            : null,
                        icon: const Icon(Icons.remove),
                      ),
                      suffixIcon: IconButton(
                        tooltip: 'Increase',
                        onPressed: (qty ?? 0) < maxQuantity
                            ? () => update((qty ?? 0) + 1)
                            : null,
                        icon: const Icon(Icons.add),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Detail('Shares held', '$held'),
                  Detail('Available cash', Money(account.balance).formatted),
                  Detail(
                    'Order value',
                    qty == null ? '—' : Money(value).formatted,
                  ),
                  const Divider(),
                  Detail(
                    'Cash after trade',
                    error == null ? Money(remaining).formatted : '—',
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Simulated order • Filled at the latest price when you submit.',
                    style: TextStyle(
                      fontSize: 13,
                      color: context.colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    key: const ValueKey('submit'),
                    style: FilledButton.styleFrom(
                      backgroundColor: buy ? null : context.colors.error,
                      foregroundColor: buy ? null : context.colors.onError,
                    ),
                    onPressed: busy || error != null
                        ? null
                        : () {
                            FocusScope.of(context).unfocus();
                            context.read<OrderBloc>().add((
                              stock: stock,
                              side: side,
                              quantity: qty!,
                            ));
                          },
                    child: busy
                        ? const SizedBox.square(
                            dimension: 22,
                            child: CircularProgressIndicator(),
                          )
                        : Text('$verb ${stock.symbol}'),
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
            Icon(
              Icons.check_circle_rounded,
              color: context.colors.primary,
              size: 64,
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
                  const Text('EXECUTED VALUE', style: section),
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
            return Empty(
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
            return const Empty(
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
                title: Text(
                  '${o.side == Side.buy ? 'Buy' : 'Sell'} ${o.stock.symbol}',
                  style: title,
                ),
                subtitle: Text(
                  '${o.quantity} × ${Money(o.price).formatted}\n${DateFormat('d MMM, HH:mm:ss').format(o.time.toLocal())}',
                ),
                trailing: Text(
                  Money(o.quantity * o.price).formatted,
                  style: digits,
                ),
              );
            },
          );
        },
      ),
    ),
  );
}
