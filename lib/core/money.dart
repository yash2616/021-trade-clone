import 'package:intl/intl.dart';

final _grouping = NumberFormat.decimalPattern('en_IN');

/// No conversion through double, even when formatting rupees.
extension type const Money(int paise) implements int {
  String get formatted {
    final n = paise.abs();
    return '${paise < 0 ? '−' : ''}₹${_grouping.format(n ~/ 100)}.${(n % 100).toString().padLeft(2, '0')}';
  }

  String get signed => '${paise > 0 ? '+' : ''}$formatted';
}

String percent(int delta, int base) {
  if (base == 0) return '0.00%';
  final bp = roundedRatio(delta.abs(), 10000, base);
  return '${delta < 0
      ? '−'
      : delta > 0
      ? '+'
      : ''}${bp ~/ 100}.${(bp % 100).toString().padLeft(2, '0')}%';
}

/// Positive proportional amounts, half up, with no intermediate overflow.
int roundedRatio(int amount, int numerator, int denominator) =>
    ((BigInt.from(amount) * BigInt.from(numerator) +
                BigInt.from(denominator ~/ 2)) ~/
            BigInt.from(denominator))
        .toInt();
