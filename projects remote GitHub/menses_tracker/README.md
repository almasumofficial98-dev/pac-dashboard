# CycleNote

A playful, comforting, **Android-only**, **completely local-first** Flutter women's health & menses tracker. Minimal text, expressive animated 3D phase visuals, offline Excel (`.xlsx`) export, zero cloud, zero accounts, and zero `INTERNET` permission in the release APK.

## Features (v1.2.0)

- **Animated 3D Phase Orb Home**: Soft 3D-shaded floating orb (`CustomPainter`, 60fps offline) representing the current phase (**Cozy days**, **Fresh energy**, **Glow days**, **Peak glow**, **Wind down**).
- **Probably Next Period & Conceive Chance**: Displays current cycle day, estimated next period date (`~14 Jan · in 6d`), fertile window dates, and concise cycle/gap/bleed stat cards.
- **Smart Irregularity Button**: Calculated as soon as **2+ period start dates** are logged.
  - **Irregular**: Shows a friendly **`Cycle feels off? Food & tips`** button that opens a visual **Food & rhythm** page with 3D icon badges for what to eat, daily habits, and when to talk to a doctor.
  - **Regular**: **No button appears** — keeping Home clean and calm.
- **Inline Calendar Inside Add / Edit**: Tapping **`Log a day`** or **`Add`** shows an inline mini-month calendar right inside the sheet so you can switch dates effortlessly.
- **Playful Daily Check-ins**: Tag **Started!**, **Flowing**, **All done**, or **No bleeding**, plus flow, **Body clues** (cramps, pelvic pain, spotting, bloating, headache, fatigue, backache, acne, etc.), **Mood**, and a quick note — on bleeding or non-period days.
- **Excel Export (`.xlsx`) on History**: Tap **`Save as Excel`** on the History screen to generate a real 3-sheet `.xlsx` workbook (`Daily Logs`, `Cycle Intervals`, `Summary`) locally on-device and share/save it via Android's native share sheet.
- **Calendar & History**: 3 clean bottom tabs (**Home**, **Calendar**, **History**) with `S`/`E` badges, fertile shading, filters (**All**, **Bleed**, **Start / End**, **Feels**, **Notes**), and Undo on delete.

## Local-First & Offline Guarantees

- **Storage**: On-device SQLite (`sqflite`, schema v2 with automatic migration from v1) in `menses_tracker_local.db`.
- **Excel Export**: Pure-Dart `excel` + `path_provider` + `share_plus` (local file + Android share intent — zero cloud calls).
- **Zero `INTERNET` permission** in `android/app/src/main/AndroidManifest.xml`, and `android:allowBackup="false"` + `data_extraction_rules.xml` disable Android cloud backups and device transfers.

## Running & Building

Run inside `projects remote GitHub/menses_tracker/`:

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```
