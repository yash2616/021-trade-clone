import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:zto_trade_clone/core/domain/money.dart';
import 'package:zto_trade_clone/core/domain/quantity.dart';
import 'package:zto_trade_clone/features/holdings/domain/entity/portfolio_snapshot.dart';
import 'package:zto_trade_clone/features/holdings/presentation/bloc/portfolio_bloc.dart';
import 'package:zto_trade_clone/features/holdings/presentation/bloc/portfolio_event.dart';
import 'package:zto_trade_clone/features/holdings/presentation/bloc/portfolio_state.dart';
import 'package:zto_trade_clone/features/market/data/repository/quote_book_repository.dart';
import 'package:zto_trade_clone/features/market/domain/entity/stock.dart';
import 'package:zto_trade_clone/features/trading/domain/entity/order.dart';
import 'package:zto_trade_clone/features/trading/domain/entity/trading_account.dart';

import '../../../support/fakes.dart';

void main() {
  late ManualFeed feed;
  late QuoteBookRepository market;
  late FakeAccountRepository account;
  Order buy(Stock stock, int shares) => Order(
    stock: stock,
    side: Side.buy,
    quantity: Quantity(shares),
    price: stock.close,
    time: DateTime.utc(2026),
  );
  setUp(() {
    feed = ManualFeed();
    market = QuoteBookRepository(feed);
    account = FakeAccountRepository(
      const TradingAccount.empty()
          .execute(buy(Stock.tcs, 1))
          .execute(buy(Stock.itc, 50)),
    );
  });
  tearDown(() async {
    await market.dispose();
    feed.dispose();
  });

  Matcher ranked(List<Stock> order, SortBy sort, {required bool descending}) =>
      isA<PortfolioState>()
          .having((s) => s.ranking.symbols, 'symbols', order)
          .having((s) => s.ranking.sort, 'sort', sort)
          .having((s) => s.ranking.descending, 'descending', descending);

  test('starts sorted by P&L, highest first', () {
    final bloc = PortfolioBloc(account, market);
    expect(bloc.state.ranking.sort, SortBy.profit);
    expect(bloc.state.ranking.descending, isTrue);
    bloc.close();
  });

  blocTest<PortfolioBloc, PortfolioState>(
    'choosing a sort applies it; choosing it again reverses it',
    build: () => PortfolioBloc(account, market),
    act: (bloc) => bloc
      ..add(const PortfolioSortSelected(SortBy.value))
      ..add(const PortfolioSortSelected(SortBy.value))
      ..add(const PortfolioSortSelected(SortBy.symbol)),
    expect: () => [
      ranked([Stock.itc, Stock.tcs], SortBy.value, descending: true),
      ranked([Stock.tcs, Stock.itc], SortBy.value, descending: false),
      ranked([Stock.itc, Stock.tcs], SortBy.symbol, descending: false),
    ],
  );

  blocTest<PortfolioBloc, PortfolioState>(
    'a fill shows at once and totals equal the sum of the rows',
    build: () => PortfolioBloc(account, market),
    act: (bloc) async {
      bloc.add(const PortfolioSubscriptionRequested());
      await pumpEventQueue();
      await account.execute(buy(Stock.infy, 2));
    },
    expect: () => [
      isA<PortfolioState>().having((s) => s.rows.keys, 'held', {
        Stock.tcs,
        Stock.itc,
        Stock.infy,
      }),
    ],
    verify: (bloc) {
      final rows = bloc.state.rows.values;
      expect(
        bloc.state.totals.value,
        rows.fold(Money.zero, (sum, r) => sum + r.value),
      );
      expect(
        bloc.state.totals.invested,
        rows.fold(Money.zero, (sum, r) => sum + r.holding.cost),
      );
    },
  );
}
