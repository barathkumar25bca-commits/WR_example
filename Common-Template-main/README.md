# Harvest Crate Estimator

The Harvest Crate Estimator helps farmers plan how many crates to prepare for a harvest. Enter the expected produce weight and crate capacity in kilograms, and the app rounds up partial crates so you never run short (for example, `127 kg` ÷ `25 kg/crate` = **6 crates**).

This repository includes a deployable Google Apps Script web app built with HTML, CSS, and JavaScript, as well as an offline-first Flutter app for Android and web.

## Google Apps Script Web App

The Apps Script version provides a responsive dashboard, produce-aware calculator, editable Google Sheets history, reports with search and date filters, CSV export, and settings. The first request creates the Sheets database and its headers. Each deployment shares its database with the users granted access; see [Google-Apps-Script/README.md](Google-Apps-Script/README.md) for deployment and access guidance.

## Flutter App

## Flutter App Features

- **Estimator**: Enter expected produce weight and crate capacity in kg with validation for empty, non-positive, non-finite, and overflowing values. Displays the rounded-up crate count clearly after tapping **Calculate**.
- **History**: Automatically saves every calculation locally using `SharedPreferences` (newest first). View saved estimates offline, delete individual entries, and retry cleanly if stored data cannot be loaded.
- **Settings**: Switch between **System**, **Light**, and **Dark** themes with the preference persisted locally on the device. Surfaces read/write errors if preference storage fails.
- **Responsive Shell**: Bottom `NavigationBar` switching between Estimator, History, and Settings inside a centered layout (`maxWidth: 560`).

## Screenshots

| App Shell | Estimator Result | History | Settings (Dark) | Final Estimator |
| :---: | :---: | :---: | :---: | :---: |
| ![App shell](assets/screenshots/01-dashboard.png) | ![Estimator result](assets/screenshots/02-estimator-result.png) | ![Saved history](assets/screenshots/03-history.png) | ![Dark settings](assets/screenshots/04-settings-dark.png) | ![Final estimator](assets/screenshots/05-final-estimator.png) |

## Tech Stack

- **Framework**: Flutter (Android & Web)
- **Language / SDK**: Dart `^3.14.4`
- **App Version**: `1.0.0+1`
- **Dependencies**:
  - `material_ui: ^1.1.0`
  - `shared_preferences: ^2.5.6`
- **Dev Dependencies**:
  - `flutter_test`
  - `flutter_lints: ^6.0.0`

## Project Structure

```text
.
├── Source-Code/                     # Flutter application (run flutter commands here)
│   ├── lib/
│   │   ├── main.dart                # Entry point
│   │   ├── app.dart                 # MaterialApp, theme persistence, navigation & pages
│   │   └── core/
│   │       ├── models/
│   │       │   └── harvest_calculation.dart
│   │       ├── services/
│   │       │   └── calculation_history_store.dart
│   │       ├── theme/
│   │       │   └── app_theme.dart
│   │       └── utils/
│   │           └── crate_calculator.dart
│   ├── test/
│   │   ├── widget_test.dart
│   │   └── core/
│   │       ├── services/calculation_history_store_test.dart
│   │       └── utils/crate_calculator_test.dart
│   ├── android/                     # Android platform project
│   ├── web/                         # Web platform project
│   ├── pubspec.yaml
│   └── README.md                    # App-level quick notes
├── Google-Apps-Script/              # Deployable Apps Script web app (Code.gs + Index.html)
├── assets/
│   └── screenshots/                 # Documentation screenshots
├── apk/                             # Target folder for built release APKs (generated)
├── setup/                           # Template agent skill, workflow docs & keylogger source
├── IMPLEMENTATION_PLAN.md           # Milestones, scope & verification plan
├── CHANGELOG.md                     # Commit-by-commit progression history
└── README.md
```

## Getting Started

All Flutter commands should be run inside `Source-Code/`.

### Install dependencies

```powershell
cd Source-Code
flutter pub get
```

### Run the app

**Web (Chrome):**

```powershell
flutter run -d chrome --web-port=8080
```

**Android (connected device or emulator):**

```powershell
flutter run
```

> Android runs and release builds require Android Studio and the Android SDK.

## Verify & Test

```powershell
cd Source-Code
flutter analyze
flutter test
```

Tests cover:
- Crate calculation rounding (`127 / 25 = 6`), exact multiples (`125 / 25 = 5`), small partial loads (`2 / 25 = 1`), invalid input rejection, and overflow handling.
- Local history persistence (save/reload, newest-first ordering, delete, and malformed JSON reporting).
- Widget flows for the estimator, navigation, history, and theme settings.

## Build

**Web release:**

```powershell
cd Source-Code
flutter build web
```

**Android release APK** (requires Android SDK):

```powershell
cd Source-Code
flutter build apk --release
Copy-Item .\build\app\outputs\flutter-apk\app-release.apk ..\apk\harvest_crate_estimator-1.0.0.apk
```

See [apk/README.md](apk/README.md) for installation and signing notes. No prebuilt APK is committed in `apk/` yet because the Android SDK was not installed in the build environment.

## Offline Storage

The app stores data locally via `SharedPreferences`:

| Key | Format | Purpose |
| --- | --- | --- |
| `harvest_calculation_history` | JSON array of `HarvestCalculation` | Saved estimates (`id`, `produceWeightKg`, `crateCapacityKg`, `requiredCrates`, `calculatedAt`) |
| `harvest_theme_mode` | `ThemeMode.name` (`system` / `light` / `dark`) | Persisted appearance setting |

## Documentation & Commit Workflow

- [IMPLEMENTATION_PLAN.md](IMPLEMENTATION_PLAN.md) — product goal, screens, milestones, and verification plan.
- [CHANGELOG.md](CHANGELOG.md) — progression log recorded per commit.
- [setup/AGENTS.md](setup/AGENTS.md) — repository commit workflow using the two-commit progression skill in `setup/.agents/skills/commit-progression-changelog-builder/`.
