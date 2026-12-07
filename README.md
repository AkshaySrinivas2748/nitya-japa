# Japa Counter

An offline-first Flutter application for tracking daily **Japa** mantra repetitions, **Mala** cycles, and optional **Pradakshine** counts—built with local SQLite persistence and zero cloud dependencies.

## Features

- **Japa & Pradakshine Tracking:** Count daily repetitions, completed malas (default 108 beads per mala, customizable per Japa), and optional Pradakshine rounds.
- **Multi-Script Mantra Support:** Switch mantra scripts on the fly between **English (`en`)**, **Hindi (`hi`)**, and **Kannada (`kn`)** for both built-in presets and custom Japa entries while keeping the app interface in English.
- **Built-in & Custom Japa Types:** Start quickly with suggested mantra presets or create and edit custom Japa types with per-language mantra text, custom beads-per-mala targets, and Pradakshine toggles.
- **History & Date Filtering:** Review daily logs with summary totals (**Total Japa**, **Malas**, **Pradakshine**), filter by Japa type or date range (**All Dates**, **Last 7 Days**, **Last 30 Days**, **Custom Range**), and delete individual entries.
- **Local Database Backup & Restore:** Export and restore your SQLite (`.db`) database locally via the system file picker.
- **Tactile & Hardware Controls (Android):**
  - Optional vibration feedback upon completing a mala.
  - Optional hardware volume button counting without changing system volume.
- **Material 3 Theming:** Supports **System**, **Light**, and **Dark** themes.

## Tech Stack

- **Framework:** Flutter (Dart)
- **State Management:** `flutter_bloc` (`CountCubit`, `HistoryCubit`, `LocaleCubit`, `ThemeCubit`)
- **Local Storage:** `sqflite` (SQLite) & `shared_preferences`
- **Packages:** `equatable`, `file_picker`, `vibration`

## Project Structure

```text
lib/
├── data/
│   └── data_sources/
│       └── local/          # SQLite database helper, migrations, and queries
├── domain/
│   └── models/             # JapaType, DailyJapaLog, DefaultJapaPreset
└── presentation/
    ├── cubit/              # CountCubit, HistoryCubit, LocaleCubit, ThemeCubit
    ├── screens/            # Home/Counter, History, Settings
    └── widgets/            # Reusable inputs and UI components