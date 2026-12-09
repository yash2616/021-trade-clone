# 001 · Feature boundaries and state

**Decision** — Keep Dart-only trading rules, portfolio projections and repository contracts separate from Flutter. The composition root (`AppDependencies`) builds the dependencies once, provides them above the navigator as interfaces and disposes them together. Each test can build a separate graph. Layer and dependency rules are in [006](006-clean-architecture.md).

Watchlist events are processed sequentially and shown optimistically, then rolled back if saving fails. The ticket's form rules live in `TicketCubit`; `OrderBloc` accepts one submission at a time. Quote and portfolio Cubits represent ongoing observations. A receipt belongs to a single route and cannot trigger navigation in another ticket.

**Trade-off** — A single application-wide state object would be smaller initially. Separating models by rate of change keeps form input, persisted orders and frequent quotes independent and allows narrow widget subscriptions.
