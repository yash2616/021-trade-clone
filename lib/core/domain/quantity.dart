/// A whole, non-negative number of shares.
///
/// Fractions, negatives and values above [maximum] cannot be represented,
/// so an order or holding built from a `Quantity` never needs to re-check
/// them.
extension type const Quantity._(int shares) implements Object {
  /// Keeps ten fully held stocks at the price ceiling inside signed int64.
  static const maximum = 1000000000;
  static const zero = Quantity._(0);

  factory Quantity(int shares) {
    if (shares < 0 || shares > maximum) {
      throw ArgumentError.value(shares, 'shares', 'Out of range');
    }
    return Quantity._(shares);
  }

  /// A positive whole number typed by the user, or `null`.
  static Quantity? tryParse(String raw) {
    if (!RegExp(r'^[0-9]+$').hasMatch(raw)) return null;
    final shares = int.tryParse(raw);
    return shares != null && shares > 0 && shares <= maximum
        ? Quantity._(shares)
        : null;
  }

  Quantity operator +(Quantity other) => Quantity(shares + other.shares);
  Quantity operator -(Quantity other) => Quantity(shares - other.shares);
  bool operator <(Quantity other) => shares < other.shares;
  bool operator >(Quantity other) => shares > other.shares;
  bool get isZero => shares == 0;
}
