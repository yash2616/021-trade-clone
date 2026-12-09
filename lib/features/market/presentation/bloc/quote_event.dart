sealed class QuoteEvent {
  const QuoteEvent();
}

/// Starts following the stock's live price. Added once, when the bloc is
/// created; closing the bloc ends the subscription.
final class QuoteSubscriptionRequested extends QuoteEvent {
  const QuoteSubscriptionRequested();
}
