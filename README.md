# 021 Trade

A Flutter paper-trading app for Android and iOS. Start with ₹10,00,000 in virtual cash, follow ten simulated stocks and place market orders. The app works offline after installation. All balances, prices and trades are simulated.

<p align="center">
  <img src="docs/screens/market.png" width="23%" alt="Market breadth and live quotes">
  <img src="docs/screens/watchlists.png" width="23%" alt="Custom watchlist with drag handles">
  <img src="docs/screens/ticket.png" width="23%" alt="Buy ticket and projected cash">
  <img src="docs/screens/holdings.png" width="23%" alt="Live holdings and unrealized return">
</p>

**Walkthrough** — The separate submission attachment `021-Trade-walkthrough.mp4` runs for 2 minutes 53 seconds. It shows watchlist editing, rejected and filled orders, portfolio updates, a database reopen and the developer console.

## Run

Use Flutter stable with Dart 3.13.1 or newer and a configured Android or iOS device. The project was developed with Flutter 3.47.1. No credentials, backend, code generation or FVM configuration are needed.

```sh
flutter pub get
flutter run
```

If multiple devices are connected, choose a mobile target. The generated web scaffold is outside the supported targets. The app follows the system theme and reduced-motion preference.

## Try the four features

1. **Market** shows the ten stocks. Daily changes use the previous close. Green and red flashes compare successive trades, so a stock down for the day can still flash green.
2. **Watchlists** starts with Favourites. Use **+** to create a list and **Edit stocks** to change membership. Drag the handle to reorder. Remove a symbol with the minus button, or use the menu to rename or delete the list.
3. **Market order** opens from any symbol. Enter a whole quantity or use **Max buy**. The estimate changes while the ticket is open. After submission, the [receipt](docs/screens/receipt.png) preserves the fill, total and resulting balance.
4. **Holdings** groups purchases by stock. Tap the sort label for P&L, symbol or current value and the arrow to reverse direction. Tap a holding to sell some or all shares. The clock icon opens [order history](docs/screens/history.png).

Close and relaunch the app to check lists, their ordering, cash, holdings and receipts. The simulated market starts a fresh session, so current valuations can change after relaunch.

## Debug controls

Long-press the page title in a debug build. The console reports measured tick throughput and active quote subscriptions. Pause the feed or select 1, 5 or 10 ticks per stock per second. Try bull, bear or high-volatility scenarios.

For a reproducible sorting check, choose **Populate all holdings**, confirm, select **P&L crossover** and return to Holdings with P&L descending. RELIANCE and TCS exchange ranks every three seconds. **Populate all holdings** and **Reset demo account** replace local orders, holdings and cash after confirmation. Watchlists are preserved.

## Design

```mermaid
flowchart LR
  Feed[Mock feed] --> Quotes[Shared quote book]
  Quotes --> Rows[Market and watchlist rows]
  Quotes --> Ticket[Order ticket]
  Quotes --> Portfolio[Portfolio projection]
  Ticket --> Place[PlaceOrder]
  Place --> Account[Account repository]
  Account --> DB[(SQLite)]
  Lists[Watchlist repository] --> DB
  Account --> Portfolio
  Portfolio --> Summary[Totals and keyed holdings]
```

The composition root owns the feed and database for one app session. Constructor-injected contracts isolate pure Dart business rules from SQLite and Flutter. A stock subscription immediately receives the current quote. The account repository publishes after a successful commit. The portfolio derives all rows and totals from one snapshot and batches tick-driven projections to one per display frame.

The wallet, executed prices and remaining investment are integer paise. A buy adds its fill value to cost. A partial sale removes a proportional amount rounded half-up once. A full exit clears the position. Average price is rounded only for display. P&L is unrealized and the total percentage uses total invested cost. Sales credit the wallet. No leverage, brokerage, taxes or short selling are simulated.

### Decision records

[Architecture](docs/decisions/001-architecture.md) · [Money](docs/decisions/002-money.md) · [Quotes](docs/decisions/003-quotes.md) · [Transactions](docs/decisions/004-storage.md) · [Rendering](docs/decisions/005-rendering.md)

## Verify

```sh
dart format --output=none --set-exit-if-changed lib test integration_test test_driver
flutter analyze
flutter test --coverage
flutter test integration_test/trading_test.dart -d <mobile-device-id>
```

The tests cover 10,000 seeded order attempts, fractional input, competing buys, a forced SQL rollback, switching quote subscriptions, row isolation, live ranking, both themes and duplicate submission. The native test uses its own database, tears down the app, closes SQLite and reopens it before checking the restored account. Pass `--dart-define=WALKTHROUGH=true` to the native test for a paced demonstration with stress controls.

The [CI workflow](.github/workflows/flutter.yml) checks formatting, analysis and tests, then builds an Android debug APK and uploads it with coverage.

## Performance

Run the following on a physical device to collect profile-mode measurements.

```sh
flutter drive --profile -d <device-id> --driver=test_driver/integration_test.dart --target=integration_test/profile_test.dart
```

The benchmark alternates scroll directions with ten open positions for 60 seconds per rate. It reports actual feed throughput, build and raster P95, process RSS, listener count and the percentage of measured frames where either stage exceeded the display interval. The goal is below 1% over budget on physical hardware. The harness reports data without claiming the target passed.

See [local verification results](docs/verification.md) for the devices, limitations and measured results.
