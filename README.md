# MediLog

**An Offline Medicine Reminder and Dose Tracking Application Using Flutter and SQLite**

Made by **Muhammad Aqib Tayyab** · Solo semester project · Android

MediLog reminds you to take your medicines and keeps a private, on-device record of what you report taking. Add a medicine, pick a time and weekdays, and at that time a notification appears with **Snooze 10 min** and **Taken** buttons. Everything works offline: no account, no cloud, no analytics.

> **Safety notice.** MediLog stores user-entered medicine schedules and self-reported dose records. It does not verify prescriptions or ingestion, provide medical advice, or guarantee notification delivery. Follow a qualified healthcare professional's instructions. Do not change, double or stop medicine because of this app. Data is stored in ordinary SQLite in app-private storage and is **not encrypted** by MediLog.

## Status (honest)

- Builds and runs on a Samsung Galaxy A20s (Android 11); the four tabs open and a reminder notification was delivered.
- **Not yet verified on a device:** Snooze/Taken from the notification with the app closed, release-mode behaviour, reboot restore, next-day delivery, battery-saving effects. See `docs/TEST_RESULTS.md` (every test is recorded as *Not run* until observed).
- Performance on a low-end phone is being measured and improved. Judge speed with `flutter run --release`, not debug mode.

## Screens

| Tab | What it does |
|-----|--------------|
| Reminders | Alarm-style list with large times, on/off switch, medicine, dose, days and a status line (Upcoming, Pending, Snoozed until, Taken, Skipped, Overdue). Tap the status line for Taken / Skip / Undo. |
| Medicines | Search, add, edit, archive, controlled permanent delete. |
| History | Past doses (Taken / Skipped / Unconfirmed), filter by medicine, Undo. |
| Settings | Notification and exact-timing status, "scheduled through" date, confirmed reset of all data, About. |

*(Add screenshots here using fictional demo data only.)*

## How it works

- **Dated one-shot notifications** in a rolling **14-day window**. Each notification carries its dose id, so a button press always maps to the exact dose. Ids: regular `doseId*2`, snooze `doseId*2+1`.
- **Taken** and **Snooze** are single conditional SQL updates, safe even when the app and the notification background isolate act at nearly the same time. Repeated taps are harmless.
- **Snoozed** and **Overdue** are derived for display and never stored. Stored status is `pending`, `taken` or `skipped`.
- The window is topped up on app start, resume, after edits and after every notification action.

### Limits you should know

- The 14-day window is finite. If the app is never opened and no notification is answered for 14 days, reminders stop (a notice is scheduled near the end, but it is not guaranteed).
- Force-stopped apps and aggressive battery saving can delay or block reminders (Android behaviour).
- Without the exact-alarm permission, reminders may arrive a few minutes late.
- Tested on one device so far.

## Architecture

```
UI pages -> ChangeNotifier view models -> Coordinators (Reminder, Dose)
  -> Repositories (Medicine, Reminder, Dose, Meta) -> DatabaseService (sqflite)
  -> NotificationGateway -> Android scheduler      HorizonService keeps the window filled
Notification button (app may be closed) -> top-level background callback
  -> own dependencies in a separate isolate -> ActionProcessor -> DoseCoordinator
```

```
lib/
  app/            app shell, bootstrap, theme
  application/    coordinators, horizon service, action processor
  core/           clock, constants, validation, ids, time utils
  data/           database service, models, repositories
  features/       reminders, medicines, history, settings
  platform/       background notification callback
  services/       notification gateway
  ui/shared/      shared widgets (logo, banners, status line)
test/             pure-logic unit tests
docs/             spike checklist and test results
```

Tables: `medicines`, `reminders`, `dose_logs`, `app_metadata`. Foreign keys on, `UNIQUE(reminder_id, reminder_version, local_date)`, versioned migrations.

## Tech stack

Flutter 3.47.7 · Dart 3.13.5 · sqflite 2.4.4+2 · flutter_local_notifications 22.3.2 · timezone 0.11.2 · Android Gradle Plugin 9.1.0 · Gradle 9.3.1 · Android only (minSdk 24).

## Build and run

Requirements: Flutter SDK, Android Studio (SDK Platform 36/37, Build-Tools 36.0.0, **NDK 28.2.13676358** installed by hand), a phone with USB debugging.

```bash
git clone <this repository>
cd medilog
flutter pub get
flutter analyze
flutter test
flutter run --release          # use a real phone; release mode behaves differently
flutter build apk --release    # build/app/outputs/flutter-apk/app-release.apk
```

Linux only, if `adb devices` shows no permissions: add a udev rule for your phone's vendor id (Samsung is `04e8`).

## Privacy

Data stays on the device. No network use by the app code, no analytics, Android backup disabled, generic notification text on the lock screen, no health data in logs. Use fictional data in demos and screenshots.

## License

No license has been chosen yet. All rights reserved by the author until one is added.
