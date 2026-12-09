import 'package:flutter_test/flutter_test.dart';

import 'package:zto_trade_clone/core/services/analytics/contract/analytics.dart';
import 'package:zto_trade_clone/core/services/analytics/implementation/analytics_hub.dart';
import 'package:zto_trade_clone/core/services/analytics/implementation/provider_adapters.dart';

void main() {
  test(
    'routes an immutable event to multiple providers even when one fails',
    () async {
      final delivered = <String>[];
      final errors = <Object>[];
      final analytics = AnalyticsHub([
        CallbackAnalyticsProvider(
          (_, _) async => throw StateError('Provider unavailable'),
        ),
        CallbackAnalyticsProvider((name, properties) async {
          await Future<void>.delayed(Duration.zero);
          delivered.add('$name ${properties['side']}');
          expect(() => properties['side'] = 'sell', throwsUnsupportedError);
        }),
        ConsoleAnalyticsProvider(delivered.add),
      ], onError: (error, _) => errors.add(error));
      final properties = {'side': 'buy'};
      analytics.track(AnalyticsEvent.orderFilled, properties);
      properties['side'] = 'sell';
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(
        delivered,
        containsAll(['orderFilled buy', '[analytics] orderFilled {side: buy}']),
      );
      expect(errors, hasLength(1));
      expect(errors.single, isA<StateError>());
    },
  );
}
