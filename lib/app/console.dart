import 'dart:async';

import 'package:flutter/material.dart';

import 'package:zto_trade_clone/features/market/data/source/local/mock_market_feed.dart';

import '../core/ui.dart';
import 'session.dart';

class Console extends StatefulWidget {
  const Console(this.session, {super.key});
  final Session session;
  @override
  State<Console> createState() => _ConsoleState();
}

class _ConsoleState extends State<Console> {
  late final feed = widget.session.feed;
  late final quotes = widget.session.quotes;
  late final Timer timer;
  int rate = 0;
  bool busy = false;
  String? result;

  @override
  void initState() {
    super.initState();
    var previous = quotes.sequence;
    final elapsed = Stopwatch()..start();
    timer = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(
        () => rate =
            ((quotes.sequence - previous) * 1000 / elapsed.elapsedMilliseconds)
                .round(),
      );
      previous = quotes.sequence;
      elapsed.reset();
    });
  }

  @override
  void dispose() {
    timer.cancel();
    super.dispose();
  }

  Future<void> reset(bool populate) async {
    if (!await confirm(
          context,
          'Replace demo account?',
          'This clears orders and holdings and resets cash.${populate ? ' Ten example buys will then be placed.' : ''}',
          'Replace',
        ) ||
        !mounted) {
      return;
    }
    setState(() => busy = true);
    try {
      await widget.session.account.reset(populate: populate);
      result = populate ? 'Ten positions created.' : 'Demo account reset.';
    } catch (_) {
      result = 'Could not update account. Try again.';
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Expanded(child: Text('Developer console', style: title)),
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
          Detail('Ticks / second', '$rate'),
          Detail('Market listeners', '${quotes.listeners}'),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Run market feed'),
            value: !feed.paused,
            onChanged: (v) => setState(() => feed.configure(paused: !v)),
          ),
          const Text('TICKS PER STOCK / SECOND', style: section),
          const SizedBox(height: 10),
          SegmentedButton<int>(
            segments: [
              for (final i in [1, 5, 10])
                ButtonSegment(value: i, label: Text('$i×')),
            ],
            selected: {feed.rate},
            onSelectionChanged: (v) =>
                setState(() => feed.configure(rate: v.first)),
          ),
          const SizedBox(height: 18),
          const Text('MARKET SCENARIO', style: section),
          Wrap(
            spacing: 6,
            children: [
              for (final s in Scenario.values)
                ChoiceChip(
                  label: Text(
                    const [
                      'Normal',
                      'Bull',
                      'Bear',
                      'High volatility',
                      'P&L crossover',
                    ][s.index],
                  ),
                  selected: feed.scenario == s,
                  onSelected: (_) =>
                      setState(() => feed.configure(scenario: s)),
                ),
            ],
          ),
          const SizedBox(height: 16),
          const Text(
            'Crossover swaps RELIANCE and TCS every three seconds. Populate holdings first.',
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: busy ? null : () => reset(true),
            child: const Text('Populate all holdings'),
          ),
          TextButton(
            onPressed: busy ? null : () => reset(false),
            child: const Text('Reset demo account'),
          ),
          if (result != null) Text(result!),
        ],
      ),
    ),
  );
}
