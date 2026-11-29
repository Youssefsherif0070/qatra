# Qatra (قطرة)

A calm blood-glucose log for Android and iOS, built with Flutter. Record readings in two taps, get
reminders, and hand your doctor a clean PDF report. Arabic and English, right to left, light and dark.

Qatra (قطرة) means "drop" in Arabic.

![Qatra in dark mode: Today, Readings, Statistics and Settings](docs/screenshots/dark-mode.png)

| Readings and the PDF report | Statistics |
| --- | --- |
| ![Readings list with the PDF report card](docs/screenshots/readings.png) | ![Statistics with a range summary and daily bars](docs/screenshots/statistics.png) |

## What it does

- **Log a reading** in mg/dL or mmol/L, with the meal context (fasting, before or after a meal,
  bedtime) and an optional note.
- **See the day at a glance**: last reading, how long ago, and the next dose on the Today screen.
- **Statistics**: average, highest, lowest, time in range and daily bars for the last 7, 30 or 90 days.
- **PDF report** for a doctor visit: summary, chart, daily table and notes, for any date range, then
  share, save or print it.
- **Reminders** that survive a reboot, with a test notification button.
- **Medicines** (secondary to the glucose log): schedule, dose, pause and resume, and a calendar of
  taken, skipped and missed doses.
- **Arabic and English** with full RTL, light and dark themes, and accessibility: 200% text scale,
  48dp touch targets, status never shown by color alone.
- The app records and summarizes only. It gives no medical advice and no insulin doses.

## Tech

| | |
| --- | --- |
| Framework | Flutter 3.47, Dart 3.13 |
| State | Provider (`ChangeNotifier`) with a small controller layer |
| Storage | `flutter_secure_storage` (Android Keystore / iOS Keychain) behind a small storage class, with automatic migration from older plain storage |
| Notifications | `flutter_local_notifications` + `timezone`, exact alarms when the OS allows them |
| Reports | `pdf` and `printing` |
| Type | IBM Plex Sans Arabic and Amiri, bundled |

## Run it

```
flutter pub get
flutter run -d <android device>
flutter test
```

Tests: 57 passing. `flutter analyze` reports no issues.

Release build (see [SECURITY.md](SECURITY.md) for signing):

```
flutter build apk --release
flutter build appbundle --release --obfuscate --split-debug-info=build/symbols
```

Reminders work on Android and iOS only. On web and desktop the app shows a note instead.

## Privacy

Readings are health data, so the app keeps them on the phone, encrypted, and never sends them
anywhere: the release build has no `INTERNET` permission, no accounts, no analytics and no backend.
Android cloud backup and device-to-device copy are switched off. Details and the tradeoffs are in
[SECURITY.md](SECURITY.md).

## Project structure

```
lib/
  main.dart              app entry, theme, splash to onboarding or home
  providers/             AppState (readings, reminders, settings), MedicationController
  screens/               today, readings, statistics, reminders, settings, report, add reading,
                         medicines, medicine form, dose history, onboarding, splash
  services/              storage (encrypted + migration), secure_kv, notifications, stats, pdf_report
  models/                Reading, Reminder, AppSettings, Medication, DoseLog
  widgets/               brand logo, drop visuals, navigation, shared cards and states
  theme/                 colors, tokens, Material 3 theme
  l10n/                  English and Arabic strings, kept in code
test/                    unit, widget, accessibility and regression tests
docs/                    manual test checklist, screenshots
```

## Status

Learning and portfolio project, not a medical device, and not published on any store.

- Reminders are unit and widget tested with a fake service, but delivery on a real phone has not been
  verified yet. See `docs/MANUAL_TEST_CHECKLIST.md`.
- There is no export or import yet, so moving to a new phone starts a new log.
- No app lock. The screen is visible in the recent-apps switcher.
