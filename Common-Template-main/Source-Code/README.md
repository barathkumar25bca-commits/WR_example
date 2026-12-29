# Harvest Crate Estimator

A responsive Flutter app that mirrors the Harvest Crate Estimator web experience with
the **FIELD PLANNING TOOL** branding and warm cream-and-olive palette.

## Features

- Home dashboard with calculation, harvest-weight, and crate totals plus recent activity.
- Produce-aware crate calculator with common crops, custom produce, validation,
  saved results, example values, reset, and print support.
- Editable calculation history with individual and bulk deletion.
- Searchable reports with crop and date filters and CSV sharing/export.
- Settings for the calculation method, units, and deletion confirmation.
- Calculation history and preferences persist locally and work offline.

The page navigation wraps on narrow screens, calculator and report controls stack,
and all page content remains vertically scrollable.

## Run

```powershell
flutter pub get
flutter run -d chrome --web-port=8080
flutter run
```

`flutter run` uses a connected Android device or emulator. Android builds require
Android Studio and the Android SDK.

## Verify

```powershell
flutter analyze
flutter test
flutter build web
flutter build apk --debug
```
