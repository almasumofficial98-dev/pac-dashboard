# CycleNote (Menses Tracker)

A basic, **Android-only**, **completely local-first** Flutter app for tracking menstrual dates and personal notes. No cloud, no accounts, no analytics, and no internet permission in the release app.

## Features

- **Calendar View**: Monthly calendar with flow-intensity shading (Spotting, Light, Medium, Heavy) and dot indicators for dates that have notes.
- **Quick Logging**: Tap any date (or the **Log day** button) to mark/unmark a menses day, optionally select flow intensity, and add a personal note. You can also save note-only days.
- **Local Summary**: Shows last period start, average cycle length, average period length, and a simple estimated next start calculated strictly from on-device entries.
- **History & Filters**: Chronological list with **All**, **Menses**, and **With notes** filters, tap-to-edit, and delete with **Undo**.
- **Privacy Controls**: In-app privacy notice and **Clear all data** option in the menu.

## Local-First & Offline Guarantees

- **Storage**: On-device SQLite (`sqflite`) saved to `menses_tracker_local.db` in app-private storage.
- **No Network Permission**: `android/app/src/main/AndroidManifest.xml` does not request `android.permission.INTERNET` (only Flutter's default `debug`/`profile` manifests include it for hot reload/DevTools).
- **No Cloud Backups**: `android:allowBackup="false"`, `android:fullBackupContent="false"`, and `android/app/src/main/res/xml/data_extraction_rules.xml` exclude app databases and files from Android cloud backup and device transfer.
- **Zero Cloud Dependencies**: Uses only `sqflite`, `path`, and `intl`.

## Project Structure

```text
lib/
├── main.dart                         # App theme and SQLite repository wiring
├── models/
│   └── menses_entry.dart             # Entry model, FlowLevel enum, date key helpers
├── data/
│   ├── cycle_repository.dart         # Abstract persistence contract
│   └── sqlite_cycle_repository.dart  # Local SQLite implementation
├── utils/
│   └── cycle_stats.dart              # Period span grouping & summary calculation
├── screens/
│   └── home_shell.dart               # Calendar & History tabs, privacy menu
└── widgets/
    ├── month_calendar.dart           # Interactive monthly calendar grid
    └── entry_editor_sheet.dart       # Bottom sheet to add/edit/delete a date
```

## Running & Building

Run commands from this folder (`projects remote GitHub/menses_tracker/`):

```bash
flutter pub get
flutter analyze
flutter test

# Run on a connected Android device or emulator
flutter run

# Build a release APK (no INTERNET permission)
flutter build apk --release
```
