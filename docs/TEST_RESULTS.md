# Test results record

Every test is **Not run** until executed on a real build. Allowed statuses: Not run, Passed, Failed, Blocked.
Record: build/commit, device, Android version, build mode, steps, expected and actual result, evidence.

Unit tests written but not yet run: `test/time_utils_test.dart`, `test/dose_display_test.dart`, `test/notification_ids_test.dart`.
They cover pure logic only (weekday masks, horizon generation, derived display state, id/payload rules). There are no automated database or notification tests yet.

| ID | Test | Expected outcome | Covers | Status | Build / device / Android / mode | Evidence |
|----|------|------------------|--------|--------|----------------------------------|----------|
| T01 | Add two medicines | Independent cards and reminders | FR01 | Not run | | |
| T02 | Morning + evening for one medicine | Both persist | FR02 | Not run | | |
| T03 | Disable evening only | Morning and others stay scheduled | FR04 | Not run | | |
| T04 | Mon/Wed/Fri | Only those days get rows and notifications | FR03 | Not run | | |
| T05 | Exact/overlapping duplicate | Rejected or explicitly merged | FR02 | Not run | | |
| T06 | Snooze processed at 20:03 | One notification requested for 20:13 | FR06 | Not run | | |
| T07 | Repeated snooze taps | At most one outstanding snooze | FR06 | Not run | | |
| T08 | Taken with app closed | Correct dose and time saved | FR07, FR12 | Not run | | |
| T09 | Taken after snooze | Snooze cancelled; later days intact | FR07, FR08 | Not run | | |
| T10 | Ignore today's notification | Dose stays Pending; tomorrow still scheduled | FR08 | Not run | | |
| T11 | Two medicines, same time | Separate IDs, no replacement | FR02 | Not run | | |
| T12 | Stale/late action | No wrong-date or disabled-reminder update | FR07 | Not run | | |
| T13 | Cross-midnight snooze | Original dose identity retained | FR06 | Not run | | |
| T14 | Snooze reaches next same-medicine time | Snooze suppressed; dose kept | FR06 | Not run | | |
| T15 | Change time/weekdays | Old notifications removed; history kept | FR04 | Not run | | |
| T16 | Delete reminder / archive medicine | Alerts stop; history kept | FR11 | Not run | | |
| T17 | Permission denied / scheduling failure | Clear status, no false success | FR10 | Not run | | |
| T18 | Restart, reboot, release build | Actual results and limits recorded | FR12 | Not run | | |
| T19 | Large text, TalkBack, contrast | Readable cards, labelled switches | Design | Not run | | |
| T20 | Mint cold start | Mint tokens applied | Design | Not run | | |
| T21 | Restart and migration | Records preserved | FR01 | Not run | | |
| T22 | Competing Taken and Snooze | No contradictory state or late follow-up | FR06, FR07 | Not run | | |
| T23 | Reset all data | Records and notifications removed | FR11 | Not run | | |
| T24 | Re-enable reminder | Future rows only; no catch-up burst | FR04 | Not run | | |
| T25 | Prototype variants | Mint first; others prototype-only | Design | Not run | | |
| T26 | ensureHorizon after open | Horizon back to 14 days | FR13 | Not run | | |
| T27 | Horizon exhaustion | Reminders stop as documented; banner shown | FR13 | Not run | | |
| T28 | cancel(id) on one-shot | Only that notification affected | FR11 | Not run | | |
| T29 | Taken from killed app, release build | Row updated, notification gone | FR12 | Not run | | |
| T30 | App open while background action runs | No locked or corrupt database | FR12 | Not run | | |
| T31 | Exact permission revoked | Mode falls back; banner shown | FR10 | Not run | | |
| T32 | Timezone / DST / manual clock | Future instants rebuilt on resume | FR13 | Not run | | |
| T33 | Reboot | Pending notifications restored | FR12 | Not run | | |
| T34 | Action after edit | Old notification is a harmless no-op | FR07 | Not run | | |
| T35 | Dismiss notification | Dose stays Pending | FR08 | Not run | | |

T25 (prototype variants) is closed by the blueprint as prototype-only; the app ships Mint only. Mark it Passed only after confirming the app opens in Mint on a cold start (same check as T20).
