# Harvest Crate Estimator

A mobile-first Flutter app that helps farmers estimate the crates needed for a planned harvest.

Enter the expected produce weight and crate capacity in kilograms, then tap **Calculate**.
The app rounds the crate count up so the harvest can be packed without a shortfall.
Recent estimates are stored locally on the device and remain available offline.

## Run

```powershell
flutter pub get
flutter run -d chrome --web-port=8080
flutter run
```

`flutter run` uses a connected Android device or emulator. Android builds require Android
Studio and the Android SDK.

## Verify

```powershell
flutter analyze
flutter test
```

Use the **History** tab to review or delete saved estimates. **Settings** lets you select
system, light, or dark appearance.
