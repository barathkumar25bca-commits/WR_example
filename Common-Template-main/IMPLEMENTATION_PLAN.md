# Harvest Crate Estimator Implementation Plan

## Goal

Build an offline-first mobile application for farmers to estimate how many crates are required for a planned harvest. The app accepts expected produce weight and crate capacity in kilograms, validates both values, calculates the required crates using ceiling division, and clearly displays the rounded-up result.

## Screens

- **Estimator** - primary screen with produce weight and crate capacity fields, Calculate action, validation messages, and the crate result.
- **History** - saved recent calculations for quick reuse and offline reference.
- **Settings** - theme preference and lightweight app preferences.

## Bottom Navigation

- Estimator
- History
- Settings

## Data Model and Offline Persistence

- `HarvestCalculation`: id, produceWeightKg, crateCapacityKg, requiredCrates, calculatedAt.
- Store the calculation history with `SharedPreferences` as JSON for an offline-first, dependency-light implementation.
- Keep theme preference in `SharedPreferences`.
- Allow the most recent history entries to be deleted; no account or network service is required.

## Theme

- Use Material 3 with a warm agricultural color palette.
- Provide light and dark themes.
- Follow accessible touch targets and responsive layouts.

## Folder Structure

- `lib/main.dart` - app entry point.
- `lib/app.dart` - MaterialApp, theme preference, navigation, and screen UI.
- `lib/core/models/` - harvest calculation data model.
- `lib/core/services/` - offline history persistence.
- `lib/core/theme/` - shared Material 3 theme definitions.
- `lib/core/utils/` - crate calculation helper.
- `test/` - unit and widget tests.

## Milestones

| Milestone | Working Increment |
|---|---|
| M1 | Flutter project creation, app shell, dependencies, and shared theme |
| M2 | Core crate calculation helper with validation and unit tests |
| M3 | Estimator screen with inputs, keyboard handling, Calculate action, and result card |
| M4 | Offline calculation history using a local JSON/preferences service |
| M5 | History and Settings screens with bottom navigation and theme switching |
| M6 | Responsive polish, edge-case handling, final tests, and release artifacts |

## Screenshots

- M1 - app shell and navigation foundation (`assets/screenshots/01-dashboard.png`)
- M2 - logic-only calculation increment; verified by unit tests, no separate screen capture
- M3 - completed estimator screen (`assets/screenshots/02-estimator-result.png`)
- M4 - history with saved estimates (`assets/screenshots/03-history.png`)
- M5 - settings and theme state (`assets/screenshots/04-settings-dark.png`)
- M6 - final polished estimator (`assets/screenshots/05-final-estimator.png`)

## Verification

- Run `flutter analyze` after every milestone; target zero errors.
- Run `flutter test` after every milestone; target passing tests.
- At final verification run both commands and build a web release; build Android APK/AAB when the Android SDK is installed.
- Validate the example 127 kg at 25 kg crate capacity returns 6 crates.

## Risks and Open Questions

- Android APK/AAB builds require the Android SDK, which is not currently installed on this machine.
- Windows desktop build support depends on Visual Studio's Desktop development with C++ workload.
- SharedPreferences is sufficient for small offline history; a database migration is unnecessary unless larger history is later required.
- The app is mobile-first and will run responsively on Chrome for verification.
