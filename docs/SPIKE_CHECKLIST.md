# Phase 1: notification spike (physical phone, release build)

Run `flutter run --release`. Use a fictional medicine. Record each result in
`docs/TEST_RESULTS.md` (device, Android version, build mode, what you saw).

To test quickly, create a reminder for 2 to 3 minutes from now.

| # | Check | How |
|---|-------|-----|
| 1 | Notification fires with **Snooze 10 min** and **Taken** | Wait for the reminder time |
| 2 | **Taken with the app killed** updates the correct dose | Swipe the app away from Recents, press Taken, reopen: the card says Taken with a time |
| 3 | **Snooze** schedules a follow-up about 10 minutes later | Press Snooze, note the time, wait; card says "Snoozed until …" |
| 4 | Repeated Snooze taps do not create a second alert | Tap Snooze twice quickly on the follow-up |
| 5 | Taken after a snooze removes the follow-up | Snooze, then Taken from the card sheet; no follow-up arrives |
| 6 | Cancelling one dose does not affect another | Two reminders a minute apart; mark one Taken early |
| 7 | **Tomorrow's reminder remains** after Taken today | Settings shows "scheduled through"; next day it still fires without opening the app |
| 8 | Reboot restores pending notifications | Create a reminder for 5 minutes ahead, reboot, wait |
| 9 | Stale action is harmless | Edit a reminder's time while its old notification is visible, press Taken on the old one: nothing is marked taken |
| 10 | App open at the same time as a background action | Keep MediLog open, press Taken in the notification shade |

Also record: exact-timing status (Settings), Android version, phone model.

**Gate:** all pass, or the fallback in the blueprint (section 9.11, daily
anchors with an inferred date) is adopted and logged. Do not continue past a
critical failure.
