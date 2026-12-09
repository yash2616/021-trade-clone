enum AnalyticsEvent { screenOpened, watchlistChanged, orderFilled }

abstract interface class AnalyticsProvider {
  Future<void> track(AnalyticsEvent event, Map<String, String> properties);
}

abstract interface class AnalyticsService {
  void track(AnalyticsEvent event, [Map<String, String> properties = const {}]);
}
