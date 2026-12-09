enum WatchlistFailure {
  emptyName('Enter a name.'),
  nameTooLong('Use 30 characters or fewer.'),
  duplicateName('Name already in use'),
  storage('Changes could not be saved. Try again.');

  const WatchlistFailure(this.message);
  final String message;
}
