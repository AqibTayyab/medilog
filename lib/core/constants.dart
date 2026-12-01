/// App-wide constants. Behavioural values are documented in README.md
/// (decision log) so they can be defended in the viva.

const String kAppName = 'MediLog';
const String kAuthorLine = 'Made by Muhammad Aqib Tayyab';
const String kVersionLabel = 'Version 0.1.0 · planning baseline, tests not yet run';

/// Dose rows (and notifications) are created for today .. today + 13.
const int kHorizonDays = 14;

/// A warning is shown when fewer than this many days of horizon remain.
const int kHorizonWarnDays = 3;

/// Snooze length. "Ten minutes" means the delay requested after the action is
/// processed, not guaranteed delivery.
const int kSnoozeMinutes = 10;

/// A pending dose whose scheduled time passed longer ago than this is shown as
/// Overdue. Display-only; it never changes stored data. (Decision D12.)
const Duration kOverdueAfter = Duration(minutes: 30);

/// Occurrences closer than this to "now" are not scheduled.
const Duration kScheduleLead = Duration(seconds: 2);

const String kSafetyNotice =
    'MediLog stores user-entered medicine schedules and self-reported dose '
    'records. It does not verify prescriptions or ingestion, provide medical '
    'advice, or guarantee notification delivery. Follow a qualified healthcare '
    "professional's instructions. Do not change, double or stop medicine "
    'because of this application.';

const String kStorageNotice =
    'Data is kept in app-private storage on this phone. It is not encrypted '
    'by MediLog, and Android backup of the app is switched off.';
