enum TradeFailure implements Exception {
  quantity('Enter a positive whole number up to 1,00,00,00,000.'),
  funds('Insufficient funds for this order.'),
  shares('You cannot sell more shares than you own.'),
  price('No valid market price. Please retry.'),
  limit('This order exceeds the account limit.'),
  storage('Could not save your order. Please retry.');

  const TradeFailure(this.message);
  final String message;
}
