import 'dart:async';

import '../contract/analytics.dart';

/// A provider failure cannot block an order or prevent another provider
/// from receiving the same immutable event.
class AnalyticsHub implements AnalyticsService {
  AnalyticsHub(Iterable<AnalyticsProvider> providers, {this.onError})
    : _providers = List.unmodifiable(providers);

  final List<AnalyticsProvider> _providers;
  final void Function(Object error, StackTrace stack)? onError;

  @override
  void track(
    AnalyticsEvent event, [
    Map<String, String> properties = const {},
  ]) {
    if (_providers.isEmpty) return;
    final payload = Map<String, String>.unmodifiable(properties);
    for (final provider in _providers) {
      unawaited(_send(provider, event, payload));
    }
  }

  Future<void> _send(
    AnalyticsProvider provider,
    AnalyticsEvent event,
    Map<String, String> payload,
  ) async {
    try {
      await provider.track(event, payload);
    } catch (error, stack) {
      onError?.call(error, stack);
    }
  }
}
