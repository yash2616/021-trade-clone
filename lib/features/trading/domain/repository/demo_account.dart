/// Debug-only account fixtures.
abstract interface class DemoAccount {
  /// Clears orders and holdings and restores the starting cash. With
  /// [populate], then buys ten shares of every stock at its previous close.
  Future<void> reset({required bool populate});
}
