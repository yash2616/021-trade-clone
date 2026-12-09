# Verification · 9 December 2026

## Redesigned app

- Static analysis passed and all 16 local tests passed. The added analytics test verifies fan-out to multiple providers and failure isolation.
- The Android native test covers company search, the watchlist edit mode, order execution and reopening the database.

- The iPhone 17 Pro simulator passed the redesigned walkthrough and captured all six screens.
- A 10-second-per-rate rerun on the same Android emulator delivered 9.95, 50.04 and 100.04 ticks/s, with one portfolio quote subscription. The debug emulator still exceeded its frame budget during scrolling. Physical profile-mode performance remains unverified.

## Initial implementation checks

- Flutter 3.47.1 stable, Dart 3.13.1 — all 15 local tests passed. Static analysis reported no issues. The tests include 10,000 seeded order attempts, a forced transaction rollback, a submission price race and a burst of 100 ticks producing a single portfolio update.
- Flutter 3.47.5 stable, Dart 3.13.4 — a local clone resolved its locked dependencies, passed analysis and built the Android debug APK. The clone was made when the suite contained 13 tests, all of which passed.
- The native scenario uses a separate SQLite file. It places five orders, covers rejection, partial and complete sales, then disposes the app and reopens its database. This tests recreation of the session without killing the OS process.
- The iPhone 17 Pro simulator (iOS 26.0) passed the extended walkthrough. The Pixel 8 Pro Android emulator passed the trading and persistence flow. The six README screenshots came from the simulator.
- The generated GitHub Actions workflow has not run on GitHub. No remote repository was configured.

## Baseline stress run

Before the visual redesign, the local Android test scrolled all ten holdings in a debug build on a headless Pixel 8 Pro emulator (1344 × 2992, 60 Hz, SwiftShader software graphics). Each rate ran for at least 60 seconds. A simulator recording and other development work ran on the same host.

| Target ticks/s | Observed ticks/s | Frames | Build P95 | Raster P95 | Over budget | End RSS |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 10 | 9.99 | 1,729 | 17.98 ms | 54.41 ms | 96.12% | 383 MiB |
| 50 | 49.99 | 1,810 | 20.09 ms | 47.56 ms | 94.31% | 391 MiB |
| 100 | 99.69 | 1,815 | 22.73 ms | 47.71 ms | 92.56% | 342 MiB |

**The frame-time goal remains unverified on physical hardware.** The debug emulator exceeded the 16.67 ms budget at every rate, even at the lowest load. An over-budget frame means either build or raster took longer than one refresh interval. This metric does not count dropped display frames directly. RSS is the process footprint at the end of each run.

The first pass delivered 46.45 and 93.23 ticks/s at the two high settings. Recovering skipped timer slots with a one-round cap brought throughput close to the configured rates. Portfolio rendering now consumes at most one updated projection per frame. There was one whole-market subscription during each holdings run.

Use the profile command in the [README](../README.md#performance) on a physical Android or iOS device for a representative result. No physical phone was connected during local verification.
