# 001 · Feature boundaries and state

**Decision** — Keep Dart-only trading rules, portfolio projections and repository contracts separate from Flutter. The application constructs a session, provides its dependencies above the navigator and disposes them together. Each test can create a separate session.

Watchlist events are processed sequentially. The ticket accepts one submission at a time. Quote and portfolio Cubits represent ongoing observations. A receipt belongs to a single route and cannot trigger navigation in another ticket.

**Trade-off** — A single application-wide state object would be smaller initially. Separating models by rate of change keeps form input, persisted orders and frequent quotes independent and allows narrow widget subscriptions.
