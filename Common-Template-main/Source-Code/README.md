# Recycling Symbol Decoder

A Flutter app for looking up packaging material codes and practical disposal guidance.

## Features

- Local reference catalog for plastic resin codes 1–7, paper PAP 20–22, metals ALU 41 and FE 40, glass GL 70–72, and e-waste/batteries.
- Material, code, and common-item search; category chips; arrow-style filters; and a 1–7 plastic-code keypad.
- Recent lookups, saved symbols, personal notes, and dark mode persisted on-device.
- Responsive symbol grid, detailed prep checklist, environmental context, FAQ guide, and five-question quiz.
- Google Maps search links for special-disposal drop-offs.

## Run and verify

```powershell
flutter pub get
flutter run -d chrome
flutter analyze
flutter test
```

Android builds need the Android SDK. The app icon and launch screen use the
green recycling brand mark.
