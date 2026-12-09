import 'dart:async';

import 'package:flutter/material.dart';

import 'package:zto_trade_clone/features/market/domain/entity/market_scenario.dart';

import 'package:zto_trade_clone/core/presentation/design_system/design_system.dart';

import 'di/app_dependencies.dart';

class Console extends StatefulWidget {
  const Console(this.dependencies, {super.key});
  final AppDependencies dependencies;
  @override
  State<Console> createState() => _ConsoleState();
}

class _ConsoleState extends State<Console> {
  late final feed = widget.dependencies.feedControl;
  late final stats = widget.dependencies.diagnostics;
  late final Timer timer;
  int rate = 0;
  bool busy = false;
  String? result;

  @override
  void initState() {
    super.initState();
    var previous = stats.ticksReceived;
    final elapsed = Stopwatch()..start();
    timer = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(
        () => rate =
            ((stats.ticksReceived - previous) *
                    1000 /
                    elapsed.elapsedMilliseconds)
                .round(),
      );
      previous = stats.ticksReceived;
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
      await widget.dependencies.demoAccount.reset(populate: populate);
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
          DetailRow('Ticks / second', '$rate'),
          DetailRow('Market listeners', '${stats.activeSubscriptions}'),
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
              for (final i in feed.supportedRates)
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
              for (final s in MarketScenario.values)
                ChoiceChip(
                  label: Text(s.label),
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
