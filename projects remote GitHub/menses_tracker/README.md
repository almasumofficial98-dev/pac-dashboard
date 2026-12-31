# CycleNote

A calm, **Android-only**, **completely local-first** Flutter women's health & menses tracker. No cloud, no accounts, no analytics, and zero `INTERNET` permission in the release APK.

## Features

- **Home Dashboard**:
  - Hero cycle-day progress ring showing the current **cycle day**, estimated **phase** (Menstrual, Follicular, Fertile window, Ovulation window, Luteal), **conception chance estimate**, and **countdown to next period**.
  - **Metrics row**: Average cycle length (start-to-start), average **middle gap** between periods, and average bleeding duration.
  - **Regularity status** & **Recent cycle intervals** showing each period stretch and the clean gap in between.
  - **Today's check-in** card and a phase-aware **What to eat & do today** preview.
- **Explicit Start & End of Bleeding Tags**:
  - Mark any day as **No bleeding**, **Start of bleeding** (`S`), **Ongoing bleeding**, or **End of bleeding** (`E`), plus optional flow intensity (**Spotting, Light, Medium, Heavy**).
- **Non-Period Days, Symptoms & Mood**:
  - Track symptoms (**Cramps, Pelvic pain, Spotting, Bloating, Headache, Fatigue, Backache, Tender breasts, Nausea, Acne**), moods (**Calm, Happy, Energetic, Sensitive, Irritable, Anxious, Low, Tired**), and personal notes on **any** day.
- **Calendar**:
  - Monthly view with `S`/`E` start & end badges, flow-intensity fills, soft sage **fertile/ovulation** shading, and symptom/mood/note dots.
- **Care & Food (100% Offline)**:
  - Phase-tailored **what to eat** and **what to do** guides, practical **irregular cycle support** habits, and a clear **when to check with a doctor** list — bundled offline with zero network calls.
- **History & Privacy**:
  - Filterable log (**All**, **Bleeding**, **Start / End**, **Symptoms & mood**, **With notes**), tap to edit, delete with **Undo**, privacy notice, and **Clear all data**.

## Local-First & Offline Guarantees

- **Storage**: On-device SQLite (`sqflite`, schema v2 with automatic migration from v1) in `menses_tracker_local.db`.
- **No Network Permission**: `android/app/src/main/AndroidManifest.xml` does not request `android.permission.INTERNET`.
- **No Cloud Backups**: `android:allowBackup="false"`, `android:fullBackupContent="false"`, and `android/app/src/main/res/xml/data_extraction_rules.xml` exclude app databases, files, and preferences from Android cloud backup and device transfer.

## Disclaimer

Cycle phase, fertile window, conception chance, and wellness tips are general educational estimates calculated locally on your device — **not** medical advice, diagnosis, treatment, or contraception.

## Project Structure

```text
lib/
├── main.dart                         # App entrypoint & SQLite wiring
├── theme/app_theme.dart              # Warm rose / sage / amber / plum wellness theme
├── models/menses_entry.dart          # MensesEntry v2, BleedingTag, FlowLevel, tags
├── data/
│   ├── cycle_repository.dart         # Abstract persistence interface
│   ├── sqlite_cycle_repository.dart  # Local SQLite v2 implementation + v1 migration
│   └── wellness_content.dart         # Offline phase food/habit & regularity guides
├── utils/cycle_stats.dart            # Start/End spans, intervals, regularity, fertility
├── screens/
│   ├── home_shell.dart               # 4-tab shell (Home, Calendar, Care, History)
│   ├── home_tab.dart                 # Home dashboard & intervals
│   └── care_tab.dart                 # Offline Care & Food guide
└── widgets/
    ├── cycle_ring_card.dart          # CustomPainter cycle-day arc hero card
    ├── month_calendar.dart           # S/E badges, flow, fertile window, dots
    └── entry_editor_sheet.dart       # Daily check-in bottom sheet
```

## Running & Building

Run inside `projects remote GitHub/menses_tracker/`:

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```
