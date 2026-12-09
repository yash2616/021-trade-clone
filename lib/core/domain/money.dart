import 'quantity.dart';

/// An amount of rupees held as a whole number of paise.
///
/// It never passes through `double`. It does not implement `int`, so paise
/// cannot be mixed with share counts by accident: the only way to multiply
/// is `price * quantity`.
extension type const Money(int paise) implements Object {
  static const zero = Money(0);

  Money operator +(Money other) => Money(paise + other.paise);
  Money operator -(Money other) => Money(paise - other.paise);
  Money operator -() => Money(-paise);
  Money operator *(Quantity quantity) => Money(paise * quantity.shares);

  bool operator <(Money other) => paise < other.paise;
  bool operator <=(Money other) => paise <= other.paise;
  bool operator >(Money other) => paise > other.paise;
  bool operator >=(Money other) => paise >= other.paise;
  int compareTo(Money other) => paise.compareTo(other.paise);

  /// -1, 0 or 1.
  int get sign => paise.sign;
  bool get isPositive => paise > 0;
  Money abs() => Money(paise.abs());

  /// How many whole units of [price] this amount covers.
  int countOf(Money price) => paise ~/ price.paise;

  /// `this × numerator ÷ denominator` for a non-negative amount, rounded
  /// half up, with no intermediate overflow.
  Money proportion(int numerator, int denominator) =>
      Money(roundedRatio(paise, numerator, denominator));
}

/// Positive proportional amounts, half up, with no intermediate overflow.
int roundedRatio(int amount, int numerator, int denominator) =>
    ((BigInt.from(amount) * BigInt.from(numerator) +
                BigInt.from(denominator ~/ 2)) ~/
            BigInt.from(denominator))
        .toInt();
