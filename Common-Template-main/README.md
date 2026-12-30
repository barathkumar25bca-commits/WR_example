# Harvest Crate Estimator

The Harvest Crate Estimator helps farmers plan how many crates to prepare for a harvest. Enter the expected produce weight and crate capacity in kilograms, and the app rounds up partial crates so you never run short (for example, `127 kg` ÷ `25 kg/crate` = **6 crates**).

This repository includes a deployable harvest-planning Google Apps Script web app and an offline-first Flutter Recycling Symbol Decoder for Android and web.

## Google Apps Script Web App

The Apps Script version provides a responsive dashboard, produce-aware calculator, editable Google Sheets history, reports with search and date filters, CSV export, and settings. The first request creates the Sheets database and its headers. Each deployment shares its database with the users granted access; see [Google-Apps-Script/README.md](Google-Apps-Script/README.md) for deployment and access guidance.

## Flutter Recycling Symbol Decoder

- **Lookup**: Search by code, material, or common item; filter by material category or symbol-arrow style; open plastic codes 1–7 with the quick number pad.
- **Local catalog**: Plastic resin codes 1–7, paper PAP 20–22, metal ALU 41 and FE 40, glass GL 70–72, and special e-waste/battery symbols.
- **Saved**: Bookmark symbols and attach short personal notes. Saved items, recent lookups, and dark mode persist with `SharedPreferences`.
- **Guide**: Expandable recycling FAQs and a five-question quiz with immediate feedback.
- **Details**: Disposal checklist, item examples, status guidance, decomposition context, copyable disposal summary, and Google Maps drop-off searches for special items.
- **Responsive and accessible**: Adaptive two-to-four-column symbol grid, Material 3 light/dark themes, and screen-reader labels for custom symbol marks.

## Tech Stack

- **Framework**: Flutter (Android & Web)
- **Language / SDK**: Dart `^3.14.4`
- **App Version**: `1.0.0+1`
- **Dependencies**:
  - `material_ui: ^1.1.0`
  - `shared_preferences: ^2.5.6`
  - `url_launcher: ^6.3.2`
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
│   │       │   ├── recycling_catalog.dart
│   │       │   └── recycling_symbol.dart
│   │       └── utils/
│   │           └── recycling_search.dart
│   ├── test/
│   │   ├── widget_test.dart
│   │   └── core/
│   │       └── utils/recycling_search_test.dart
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

Tests cover material/code/item search, combined category and symbol-style filters,
the quick keypad, bookmark/note persistence, detail navigation, and quiz feedback.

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
Copy-Item .\build\app\outputs\flutter-apk\app-release.apk ..\apk\recycling_symbol_decoder-1.0.0.apk
```

See [apk/README.md](apk/README.md) for installation and signing notes. No prebuilt APK is committed in `apk/` yet because the Android SDK was not installed in the build environment.

## Offline Storage

The app stores data locally via `SharedPreferences`:

| Key | Format | Purpose |
| --- | --- | --- |
| `recycling_bookmarks` | String list of symbol IDs | Saved recycling symbols |
| `recycling_notes` | JSON object keyed by symbol ID | Personal notes for saved symbols |
| `recycling_recent` | String list of symbol IDs | Last five recently viewed symbols |
| `recycling_dark_mode` | Boolean | Persisted appearance setting |

## Documentation & Commit Workflow

- [IMPLEMENTATION_PLAN.md](IMPLEMENTATION_PLAN.md) — product goal, screens, milestones, and verification plan.
- [CHANGELOG.md](CHANGELOG.md) — progression log recorded per commit.
- [setup/AGENTS.md](setup/AGENTS.md) — repository commit workflow using the two-commit progression skill in `setup/.agents/skills/commit-progression-changelog-builder/`.
