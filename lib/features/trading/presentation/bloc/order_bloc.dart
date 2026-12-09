import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:zto_trade_clone/core/domain/result.dart';
import 'package:zto_trade_clone/core/services/analytics/contract/analytics.dart';
import 'package:zto_trade_clone/features/trading/domain/entity/trade_failure.dart';
import 'package:zto_trade_clone/features/trading/domain/usecase/place_order.dart';
import 'package:zto_trade_clone/features/trading/presentation/bloc/order_event.dart';
import 'package:zto_trade_clone/features/trading/presentation/bloc/order_state.dart';

/// Submits one order. Taps while a submission is running are dropped, and
/// a filled ticket accepts no further submissions.
class OrderBloc extends Bloc<OrderEvent, OrderState> {
  OrderBloc(PlaceOrder place, {AnalyticsService? analytics})
    : super(const OrderIdle()) {
    on<SubmitOrder>((request, emit) async {
      if (state is OrderFilled) return;
      emit(const OrderSubmitting());
      try {
        switch (await place(request.stock, request.side, request.quantity)) {
          case Ok(value: final receipt):
            emit(OrderFilled(receipt));
            analytics?.track(AnalyticsEvent.orderFilled, {
              'side': request.side.name,
            });
          case Err(:final failure):
            emit(OrderRejected(failure));
        }
      } on Object catch (error, stack) {
        // A bug, not an expected failure: report it and free the ticket.
        emit(const OrderRejected(TradeFailure.storage));
        addError(error, stack);
      }
    }, transformer: droppable());
    on<DismissOrderFailure>((_, emit) {
      if (state is OrderRejected) emit(const OrderIdle());
    });
  }
}
