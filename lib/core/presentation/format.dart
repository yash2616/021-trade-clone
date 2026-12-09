import 'package:intl/intl.dart';

import '../domain/money.dart';

final _grouping = NumberFormat.decimalPattern('en_IN');

/// Indian digit grouping with two decimals, from an integer count of
/// hundredths. No conversion through `double`.
String _hundredths(int value) {
  final n = value.abs();
  return '${value < 0 ? '−' : ''}${_grouping.format(n ~/ 100)}.${(n % 100).toString().padLeft(2, '0')}';
}

extension MoneyFormat on Money {
  /// `₹1,23,456.78`, or `−₹…` when negative.
  String get formatted {
    final text = _hundredths(paise);
    return paise < 0 ? '−₹${text.substring(1)}' : '₹$text';
  }

  /// [formatted] with a leading `+` when positive.
  String get signed => '${paise > 0 ? '+' : ''}$formatted';

  /// Signed percentage of [base], to two decimals.
  String percentOf(Money base) => percent(paise, base.paise);
}

/// Index points stored as hundredths, such as `1,000.00`.
String points(int hundredths) => _hundredths(hundredths);

/// Signed percentage `delta / base`, rounded half up to two decimals.
String percent(int delta, int base) {
  if (base == 0) return '0.00%';
  final bp = roundedRatio(delta.abs(), 10000, base);
  final sign = delta < 0
      ? '−'
      : delta > 0
      ? '+'
      : '';
  return '$sign${bp ~/ 100}.${(bp % 100).toString().padLeft(2, '0')}%';
}
