# 005 · Render stable rows

**Decision** — Watchlist rows use a list ID and stock key. The changing price section listens to its own symbol. The market header listens to the distinct rising and falling counts. Animation controllers live inside the flash widgets.

A portfolio projection reuses unchanged position records and calculates totals and sort keys from the same book. The list selects a value-equal ranking with a symbol tie-breaker. Each keyed child selects its own row. Flutter can coalesce repeated dirty marks before painting the next frame.

**Trade-off** — Rechecking up to ten sort keys is simpler than incremental indexing. The list only needs structural work when membership, sort settings or rank changes. The profile harness scrolls through all ten positions at three feed rates to measure this trade-off.
