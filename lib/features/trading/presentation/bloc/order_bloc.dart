import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:zto_trade_clone/core/services/analytics/contract/analytics.dart';
import 'package:zto_trade_clone/features/trading/domain/entity/trade_failure.dart';
import 'package:zto_trade_clone/features/trading/domain/usecase/place_order.dart';
import 'package:zto_trade_clone/features/trading/presentation/bloc/order_event.dart';
import 'package:zto_trade_clone/features/trading/presentation/bloc/order_state.dart';

class OrderBloc extends Bloc<Submit, Execution> {
  OrderBloc(PlaceOrder place, {AnalyticsService? analytics})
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
        analytics?.track(AnalyticsEvent.orderFilled, {
          'side': request.side.name,
        });
      } on TradeFailure catch (e) {
        emit((busy: false, failure: e, receipt: null));
      } catch (_) {
        emit((busy: false, failure: TradeFailure.storage, receipt: null));
      }
    }, transformer: droppable());
  }
}
