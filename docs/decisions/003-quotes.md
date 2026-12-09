# 003 · One quote book per session

**Decision** — A single timer rotates through the fixed universe. The quote book repository updates the cache before notifying the affected symbol and whole-book subscribers. A late subscriber receives the current value immediately. The ticket reads the latest cached quote at execution entry, before any storage await.

Previous close anchors daily return. Previous tick controls the flash. The seeded generator is bounded, pauses outside the foreground and starts fresh on a new session.

**Trade-off** — Copying ten immutable quote references per tick is inexpensive and makes each snapshot coherent. A large universe would warrant partitioned updates and another round of profiling. Per-row timers would produce different prices for the same stock.
