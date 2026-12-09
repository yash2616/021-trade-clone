import 'package:zto_trade_clone/core/domain/money.dart';

enum Stock {
  reliance('RELIANCE', 'Reliance Industries', Money(142530)),
  tcs('TCS', 'Tata Consultancy Services', Money(327615)),
  infy('INFY', 'Infosys', Money(155080)),
  hdfc('HDFCBANK', 'HDFC Bank', Money(94520)),
  icici('ICICIBANK', 'ICICI Bank', Money(137845)),
  sbin('SBIN', 'State Bank of India', Money(82490)),
  itc('ITC', 'ITC Limited', Money(41965)),
  lt('LT', 'Larsen & Toubro', Money(354060)),
  airtel('BHARTIARTL', 'Bharti Airtel', Money(193410)),
  axis('AXISBANK', 'Axis Bank', Money(115535));

  const Stock(this.symbol, this.company, this.close);
  final String symbol, company;

  /// Previous close. Daily change is measured from here.
  final Money close;

  static final _bySymbol = {for (final s in values) s.symbol: s};

  /// The stock with [symbol], or `null` if it is not one of the ten.
  static Stock? tryParse(String symbol) => _bySymbol[symbol];
}
