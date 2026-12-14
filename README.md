# GGYME — Gym & Workout App

A cross-platform fitness app built with **Flutter** (Android, iOS, web, desktop targets).

## Modules
- `auth` – sign in / sign up
- `dashboard` – overview of your training
- `workout` – workout tracking
- `anatomy` – muscle and body-map reference (`assets/maps`)
- `arena` – competitive / social section
- `support` – help and support

## Getting started
```bash
git clone https://github.com/Swalex196/ggyme.git
cd ggyme
flutter pub get
flutter run
```

## Structure
```
lib/
  core/       shared infrastructure
  features/   anatomy, arena, auth, dashboard, support, workout
  shared/     reusable widgets
  main.dart
```
