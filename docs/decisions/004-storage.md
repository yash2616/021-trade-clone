# 004 · A transactional ledger

**Decision** — Each order enters an SQLite transaction, reads the authoritative wallet and positions, validates the captured fill, updates the balance and affected holding, and inserts the historical receipt. The account stream publishes only after commit. A database exception triggers rollback and leaves the ticket available for retry.

Watchlist membership and order are rewritten together. Foreign keys cascade deletion. The first-launch list is seeded only during database creation. Each feature owns its tables as versioned migrations, a database newer than the app is refused rather than reset, and rows that cannot be decoded are skipped so one damaged row cannot block launch.

**Trade-off** — Reading up to ten positions on submission is cheap and makes competing writes safe. Independent preferences writes would allow a crash to separate the balance change from its order. No market tick writes to disk.
