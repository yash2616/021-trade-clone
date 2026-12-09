# 006 · Layers, ports and the rules that keep them

**Decision** — Each feature has three layers, and imports only point inwards.

- `domain/` is plain Dart: entities, value objects, repository interfaces and use cases. It imports no Flutter, no SQLite, no other layer and nothing from `core/services` or `core/presentation`. Amounts are `Money` (paise) and share counts are `Quantity`, so `price * quantity` is the only multiplication that compiles. Entities check their own rules when built: a `Holding` cannot have zero shares, an `Order` cannot have zero quantity, a `WatchlistName` cannot be blank.
- `data/` implements the domain's interfaces. Repositories turn storage errors into domain failures and return `Result<T, Failure>`. Expected failures are values; only bugs throw.
- `presentation/` holds blocs and widgets. Business decisions, such as what an order would cost or why it would be rejected, come from the domain (`previewOrder`), not from widget code.

Features depend on each other along one acyclic graph: `market` ← `watchlist`, `market` ← `trading` ← `holdings`. No feature reads another's `data/`. When a feature needs to open another's screen it declares a navigator interface (`MarketNavigator`, `HoldingsNavigator`), and the app layer implements it.

`core/` is shared by everyone and depends on no feature. Each feature owns its tables as versioned `Migration`s; the app combines them when it opens the database.

`app/di/app_dependencies.dart` is the composition root: the only code that names concrete classes. It builds every repository and use case once and passes them down as interfaces. Debug tools reach the simulator through `MarketFeedControl`, `MarketDiagnostics` and `DemoAccount`, not the mock classes.

`test/architecture_test.dart` reads every import in `lib/` and fails the build if any rule above is broken.

**Trade-off** — Ports and a composition root add a few small files compared with constructing classes where they are used. In return each feature can be tested with fakes, a new storage engine or real market feed only touches `data/` and `app/`, and the rules are enforced by a test rather than by review.
