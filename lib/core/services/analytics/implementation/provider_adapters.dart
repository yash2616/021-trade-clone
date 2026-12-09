import '../contract/analytics.dart';

/// Map an analytics SDK's native logging call at the composition root.
class CallbackAnalyticsProvider implements AnalyticsProvider {
  const CallbackAnalyticsProvider(this.logEvent);
  final Future<void> Function(String name, Map<String, String> properties)
  logEvent;

  @override
  Future<void> track(AnalyticsEvent event, Map<String, String> properties) =>
      logEvent(event.name, properties);
}

class ConsoleAnalyticsProvider implements AnalyticsProvider {
  const ConsoleAnalyticsProvider(this.log);
  final void Function(String message) log;

  @override
  Future<void> track(
    AnalyticsEvent event,
    Map<String, String> properties,
  ) async {
    log('[analytics] ${event.name} $properties');
  }
}
