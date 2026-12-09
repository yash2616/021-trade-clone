import 'dart:math';

import 'package:flutter_test/flutter_test.dart';

import 'package:zto_trade_clone/core/domain/money.dart';
import 'package:zto_trade_clone/core/domain/quantity.dart';
import 'package:zto_trade_clone/core/presentation/format.dart';
import 'package:zto_trade_clone/features/market/domain/entity/stock.dart';
import 'package:zto_trade_clone/features/trading/domain/entity/order.dart';
import 'package:zto_trade_clone/features/trading/domain/entity/trade_failure.dart';
import 'package:zto_trade_clone/features/trading/domain/entity/trading_account.dart';

void main() {
  Order order(Side side, int quantity, int price, [Stock stock = Stock.tcs]) =>
      Order(
        stock: stock,
        side: side,
        quantity: Quantity(quantity),
        price: Money(price),
        time: DateTime.utc(2026),
      );

  test('precise partial cost allocation and complete exit', () {
    var a = const TradingAccount.empty()
        .execute(order(Side.buy, 1, 101))
        .execute(order(Side.buy, 1, 102));
    expect(a.holdings[Stock.tcs]!.cost, const Money(203));
    a = a.execute(order(Side.sell, 1, 110));
    expect(a.holdings[Stock.tcs]!.cost, const Money(101));
    a = a.execute(order(Side.sell, 1, 111));
    expect(a.holdings, isEmpty);
    expect(a.balance, TradingAccount.initialBalance + const Money(18));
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
      expect(Quantity.tryParse(raw), isNull);
    }
    expect(() => Quantity(-1), throwsArgumentError);
    expect(() => order(Side.buy, 0, 100), throwsArgumentError);
    expect(
      const TradingAccount.empty().validate(
        order(Side.buy, Quantity.maximum, 123456),
      ),
      TradeFailure.funds,
    );
  });

  test('10,000 trades preserve cash, shares, cost and replay invariants', () {
    final rng = Random(21);
    var a = const TradingAccount.empty();
    final successful = <Order>[];
    var cash = a.balance.paise;
    final shares = {for (final s in Stock.values) s: 0};
    for (var i = 0; i < 10000; i++) {
      final s = Stock.values[rng.nextInt(10)];
      final side = rng.nextBool() ? Side.buy : Side.sell;
      final q = rng.nextInt(80) - 2;
      final price = s.close.paise + rng.nextInt(5000);
      if (q < 1) {
        // Zero and negative quantities cannot even be expressed as an order.
        expect(() => order(side, q, price, s), throwsArgumentError);
        continue;
      }
      final trade = order(side, q, price, s);
      final valid = side == Side.buy ? cash >= q * price : shares[s]! >= q;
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
      expect(a.balance, Money(cash));
      expect(a.held(s), Quantity(shares[s]!));
    }
    final replay = successful.fold(
      const TradingAccount.empty(),
      (a, o) => a.execute(o),
    );
    expect(replay.balance, a.balance);
    expect(replay.holdings, a.holdings);
  });
}
