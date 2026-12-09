import 'dart:math';

import 'package:flutter_test/flutter_test.dart';

import 'package:zto_trade_clone/core/money.dart';
import 'package:zto_trade_clone/features/market/domain/entity/stock.dart';
import 'package:zto_trade_clone/features/trading/domain/entity/order.dart';
import 'package:zto_trade_clone/features/trading/domain/entity/trade_failure.dart';
import 'package:zto_trade_clone/features/trading/domain/entity/trading_account.dart';
import 'package:zto_trade_clone/features/trading/domain/usecase/parse_quantity.dart';

void main() {
  Order order(Side side, int quantity, int price, [Stock stock = Stock.tcs]) =>
      (
        stock: stock,
        side: side,
        quantity: quantity,
        price: price,
        time: DateTime.utc(2026),
      );

  test('precise partial cost allocation and complete exit', () {
    var a = const TradingAccount.empty()
        .execute(order(Side.buy, 1, 101))
        .execute(order(Side.buy, 1, 102));
    expect(a.holdings[Stock.tcs]!.cost, 203);
    a = a.execute(order(Side.sell, 1, 110));
    expect(a.holdings[Stock.tcs]!.cost, 101);
    a = a.execute(order(Side.sell, 1, 111));
    expect(a.holdings, isEmpty);
    expect(a.balance, TradingAccount.initialBalance + 18);
    expect(const Money(12345678).formatted, '₹1,23,456.78');
    expect(percent(-1, 8), '−12.50%');
  });

  test('malformed input and unsafe quantities are rejected', () {
    for (final raw in [
      '',
      '-1',
      '0',
      '0.5',
      '1e3',
      '1000000001',
      '99999999999999999999999',
    ]) {
      expect(parseQuantity(raw), isNull);
    }
    expect(
      const TradingAccount.empty().validate(
        order(Side.buy, maxQuantity, 123456),
      ),
      TradeFailure.funds,
    );
  });

  test('10,000 trades preserve cash, shares, cost and replay invariants', () {
    final rng = Random(21);
    var a = const TradingAccount.empty();
    final successful = <Order>[];
    var cash = a.balance;
    final shares = {for (final s in Stock.values) s: 0};
    for (var i = 0; i < 10000; i++) {
      final s = Stock.values[rng.nextInt(10)];
      final side = rng.nextBool() ? Side.buy : Side.sell;
      final q = rng.nextInt(80) - 2;
      final price = s.close + rng.nextInt(5000);
      final trade = order(side, q, price, s);
      final valid =
          q > 0 && (side == Side.buy ? cash >= q * price : shares[s]! >= q);
      final before = a;
      try {
        a = a.execute(trade);
        expect(valid, isTrue);
        successful.add(trade);
        final delta = side == Side.buy ? q : -q;
        cash -= delta * price;
        shares[s] = shares[s]! + delta;
      } on TradeFailure {
        expect(valid, isFalse);
        expect(a, same(before));
      }
      expect(a.balance, cash);
      expect(a.held(s), shares[s]);
      expect(
        a.holdings.values.every((h) => h.quantity > 0 && h.cost > 0),
        isTrue,
      );
    }
    final replay = successful.fold(
      const TradingAccount.empty(),
      (a, o) => a.execute(o),
    );
    expect(replay.balance, a.balance);
    expect(replay.holdings, a.holdings);
  });
}
