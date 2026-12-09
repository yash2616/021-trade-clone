import 'package:zto_trade_clone/features/holdings/domain/entity/portfolio_snapshot.dart';

sealed class PortfolioEvent {
  const PortfolioEvent();
}

/// Starts following the account and the market. Added once, when the bloc
/// is created.
final class PortfolioSubscriptionRequested extends PortfolioEvent {
  const PortfolioSubscriptionRequested();
}

/// Sorts by [sort]. Choosing the current sort again reverses the order.
final class PortfolioSortSelected extends PortfolioEvent {
  const PortfolioSortSelected(this.sort);
  final SortBy sort;
}

/// Prices of held stocks moved and a display frame is about to be drawn.
/// The bloc adds this itself, at most once per frame, so a burst of ticks
/// is projected once rather than once per tick.
final class PortfolioFrameStarted extends PortfolioEvent {
  const PortfolioFrameStarted();
}
