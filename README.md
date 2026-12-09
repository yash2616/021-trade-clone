# 021 Trade

A Flutter paper-trading app for Android and iOS. Start with ₹10,00,000 in virtual cash, follow ten simulated stocks and place market orders. The app works offline after installation. All balances, prices and trades are simulated.

![021 Trade on iPhone, showing the Market, Watchlists, Market Order and Holdings screens](docs/screens/showcase.png)

[Market](docs/screens/market.png) · [Dark theme](docs/screens/market-dark.png) · [Watchlists](docs/screens/watchlists.png) · [Order ticket](docs/screens/ticket.png) · [Holdings](docs/screens/holdings.png) · [Receipt](docs/screens/receipt.png)

**Walkthrough** — The separate submission attachment `021-Trade-walkthrough.mp4` runs for 3 minutes 13 seconds and shows stock discovery, watchlist editing, rejected and filled orders, portfolio updates, a database reopen and the developer console.

| Video time | What to look for |
| --- | --- |
| 0:00 | Live composite and search by company |
| 1:03 | Custom watchlist after reorder and removal |
| 1:11 | Estimate compared with the executed receipt |
| 1:39 | Live holdings, sorting and sell orders |
| 2:09 | Order history, restored data and stress controls |

## Run

Use Flutter stable with Dart 3.13.1 or newer. The app runs on Android, iOS and macOS, so a Mac with no simulator or phone attached can still run it as a desktop app. The project was developed with Flutter 3.47.1. No credentials, backend, code generation or FVM configuration are needed.

```sh
flutter pub get
flutter run
```

If several devices are connected, `flutter run` asks which one to use. There is no web target: SQLite storage needs a native platform, so the web scaffold was removed to stop `flutter run` from picking Chrome. The app follows the system theme and reduced-motion preference.

## Try the four features

1. **Market** shows an equal-weight simulated index, the latest stock trends and gainers and losers filters. Search by symbol or company. Daily returns use the previous close. Price flashes compare successive ticks.
2. **Watchlists** starts with Favourites. Use **+** to create a list and **Stocks** to change its membership. Tap **Edit** to reveal drag handles and removal controls. The menu renames or deletes the list.
3. **Market order** opens from any symbol. Enter a whole quantity or use **Max buy**. The estimate follows the live quote and the trade button stays anchored at the bottom. After submission, the [receipt](docs/screens/receipt.png) preserves the fill, total and resulting balance.
4. **Holdings** groups purchases by stock. Tap the sort label for P&L, symbol or current value and the arrow to reverse direction. Tap a holding to sell some or all shares. The clock icon opens [order history](docs/screens/history.png).

Close and relaunch the app to check lists, their ordering, cash, holdings and receipts. The simulated market starts a fresh session, so current valuations can change after relaunch.

## Debug controls

Long-press the page title in a debug build. The console reports measured tick throughput and active quote subscriptions. Pause the feed or select 1, 2, 5 or 10 ticks per stock per second. Try bull, bear or high-volatility scenarios.

For a reproducible sorting check, choose **Populate all holdings**, confirm, select **P&L crossover** and return to Holdings with P&L descending. RELIANCE and TCS exchange ranks every three seconds. **Populate all holdings** and **Reset demo account** replace local orders, holdings and cash after confirmation. Watchlists are preserved.

## UX decisions

- **Scan the market quickly.** Align prices and returns, show signed changes, and keep a stock’s recent trend next to its current price. The 021 Composite card shows the ten-stock basket and market breadth. Both charts use the simulator’s own price samples. [Apple Human Interface Guidelines](https://developer.apple.com/design/human-interface-guidelines/charts)
- **Keep list editing deliberate.** Pick stocks in a sheet, reorder and remove in Edit mode, and undo removals from the confirmation message. The browse view stays focused on quotes. [Zerodha MarketWatch](https://zerodha.com/z-connect/kite/introducing-new-marketwatch-on-kite-app) · [Robinhood watchlists](https://robinhood.com/us/en/support/articles/lists/)
- **Make the cost easy to check.** Keep quantity controls, available funds, estimated cost or proceeds and projected cash on the same ticket. After execution, read the actual price in the receipt. [Zerodha order window](https://support.zerodha.com/category/trading-and-markets/charts-and-orders/order/articles/kite-app-order-window)

## Architecture

```mermaid
flowchart LR
  Feed[Mock feed] --> Quotes[Shared quote book]
  Quotes --> Rows[Market and watchlist rows]
  Quotes --> Ticket[Order ticket]
  Quotes --> Portfolio[Portfolio projection]
  Ticket --> Place[PlaceOrder]
  Place --> Account[Account repository]
  Account --> Local[Account local data source]
  Lists[Watchlist repository] --> Watchlist[Watchlist local data source]
  Local --> Service[DatabaseService]
  Watchlist --> Service
  Service --> DB[(SQLite)]
  Account --> Portfolio
  Portfolio --> Summary[Totals and keyed holdings]
```

Each feature has `domain/` (plain Dart), `data/` (storage and the mock feed) and `presentation/` (blocs and widgets). Imports only point inwards, features depend on each other along one acyclic graph, and `test/architecture_test.dart` fails the build if a rule is broken. See [decision 006](docs/decisions/006-clean-architecture.md).

```text
lib/
├── app/
│   ├── di/app_dependencies.dart   Composition root: the only place that names concrete classes
│   ├── navigation/                Implements each feature's navigator interface
│   └── database.dart              Opens SQLite with every feature's migrations
├── core/
│   ├── domain/                    Money, Quantity, Result
│   ├── presentation/              Formatting and the design system
│   └── services/                  Database and analytics contracts and adapters
└── features/                      market ← watchlist, market ← trading ← holdings
    └── <feature>/
        ├── domain/                Entities, value objects, repository interfaces, use cases
        ├── data/                  Repository implementations, local sources, migrations
        └── presentation/          Blocs, screens, widgets, navigator interfaces
```

`AppDependencies` builds the feed, database and repositories once per app session and hands them to the widget tree as interfaces. Repositories return `Result<T, Failure>` for expected failures, so blocs handle every outcome with an exhaustive `switch`. Each feature declares its own tables as versioned migrations. The debug console controls the simulator through `MarketFeedControl` and `MarketDiagnostics` rather than the mock classes. Analytics events flow through one `AnalyticsService`, whose hub can fan events out to several providers; debug builds log to the console and release builds send nothing. A stock subscription immediately receives the current quote. The account repository publishes after a successful commit. The portfolio derives all rows and totals from one snapshot and batches tick-driven projections to one per display frame.

The wallet, executed prices and remaining investment are integer paise. A buy adds its fill value to cost. A partial sale removes a proportional amount rounded half-up once. A full exit clears the position. Average price is rounded only for display. P&L is unrealized and the total percentage uses total invested cost. Sales credit the wallet. No leverage, brokerage, taxes or short selling are simulated.

### Decision records

[Architecture](docs/decisions/001-architecture.md) · [Money](docs/decisions/002-money.md) · [Quotes](docs/decisions/003-quotes.md) · [Transactions](docs/decisions/004-storage.md) · [Rendering](docs/decisions/005-rendering.md) · [Clean architecture](docs/decisions/006-clean-architecture.md)

## Verify

```sh
dart format --output=none --set-exit-if-changed lib test integration_test test_driver tool
flutter analyze
flutter test --coverage
flutter test integration_test/trading_test.dart -d <device-id>   # a phone, a simulator or macos
```

The tests cover the layer rules, 10,000 seeded order attempts, database upgrades and damaged rows, optimistic watchlist edits and rollback, live ticket estimates, fractional input, competing buys, a forced SQL rollback, switching quote subscriptions, row isolation, live ranking, both themes and duplicate submission. The native test uses its own database, tears down the app, closes SQLite and reopens it before checking the restored account. Pass `--dart-define=WALKTHROUGH=true` to the native test for a paced demonstration with stress controls.

The [CI workflow](.github/workflows/flutter.yml) checks formatting, analysis and tests, then builds an Android debug APK and uploads it with coverage.

## Performance

Run the following on a physical device to collect profile-mode measurements.

```sh
flutter drive --profile -d <device-id> --driver=test_driver/integration_test.dart --target=integration_test/profile_test.dart
```

The benchmark alternates scroll directions with ten open positions for 60 seconds per rate. It reports actual feed throughput, build and raster P95, process RSS, listener count and the percentage of measured frames where either stage exceeded the display interval. The goal is below 1% over budget on physical hardware. The harness reports data without claiming the target passed.

See [local verification results](docs/verification.md) for the devices, limitations and measured results.
