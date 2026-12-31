# Workspace Instructions

## New Projects Location

- Whenever the user asks to create or start a **new project** in this repository, create a dedicated subfolder inside `projects remote GitHub/` (e.g., `projects remote GitHub/<project-name>/`).
- Place all files, source code, dependencies, configs, and documentation for that new project inside that subfolder, and run commands/work inside it.
- Do not mix new project files into the root `pac-dashboard` app directories (`app/`, `data/`, `web/`) unless the user explicitly asks to modify the existing PAC dashboard.

## Updated APK Convention

- Whenever building a new release APK for a Flutter Android project inside `projects remote GitHub/<project-name>/`, **always** copy the latest release APK to `projects remote GitHub/<project-name>/updated.apk` so the newest installable APK is always present in the GitHub project directory.
- When pushing the release to GitHub for CycleNote (`menses_tracker`), also update `updated.apk` at the root of the `cyclenote-apk` branch alongside the versioned `CycleNote-v<version>.apk`.
