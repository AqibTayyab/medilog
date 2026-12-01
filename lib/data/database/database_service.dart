import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Opens the SQLite database once per isolate.
///
/// Multi-isolate rules (sqflite docs, see README):
///  * singleInstance: true  -> the main isolate and the notification-action
///    isolate share one native connection to the same file.
///  * Transactions are NOT cross-isolate safe, so the background path only
///    runs single conditional statements.
///  * No background isolate may close the database. This class therefore has
///    no close() method at all.
class DatabaseService {
  DatabaseService({String? pathOverride}) : _pathOverride = pathOverride;

  static const int schemaVersion = 1;
  static const String _fileName = 'medilog.db';

  final String? _pathOverride;
  Future<Database>? _opening;

  Future<Database> get database => _opening ??= _open();

  Future<Database> _open() async {
    final path = _pathOverride ?? p.join(await getDatabasesPath(), _fileName);
    return openDatabase(
      path,
      version: schemaVersion,
      singleInstance: true,
      onConfigure: (db) async {
        // Must be enabled on every open.
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        final batch = db.batch();
        for (final statement in _createStatements) {
          batch.execute(statement);
        }
        await batch.commit(noResult: true);
      },
      onUpgrade: _onUpgrade,
    );
  }

  /// Ordered, versioned migrations: statements applied when upgrading TO the
  /// given version. Tables are never dropped as a normal upgrade strategy.
  /// Version 1 is the baseline, so the map is empty for now.
  static const Map<int, List<String>> _migrations = <int, List<String>>{
    // 2: ['ALTER TABLE medicines ADD COLUMN ...'],
  };

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    for (var v = oldVersion + 1; v <= newVersion; v++) {
      final steps = _migrations[v];
      if (steps == null) continue;
      final batch = db.batch();
      for (final s in steps) {
        batch.execute(s);
      }
      await batch.commit(noResult: true);
    }
  }

  /// Deletes every row (history, reminders, medicines, settings).
  /// AUTOINCREMENT counters are intentionally not reset, so ids stay unique.
  /// Main isolate only.
  Future<void> wipeAll() async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.rawDelete('DELETE FROM dose_logs');
      await txn.rawDelete('DELETE FROM reminders');
      await txn.rawDelete('DELETE FROM medicines');
      await txn.rawDelete('DELETE FROM app_metadata');
    });
  }

  static const List<String> _createStatements = <String>[
    '''
CREATE TABLE medicines (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  name TEXT NOT NULL CHECK (length(trim(name)) BETWEEN 1 AND 80),
  dose_text TEXT NOT NULL DEFAULT '' CHECK (length(dose_text) <= 80),
  notes TEXT NOT NULL DEFAULT '' CHECK (length(notes) <= 500),
  archived INTEGER NOT NULL DEFAULT 0 CHECK (archived IN (0,1)),
  created_at_utc INTEGER NOT NULL,
  updated_at_utc INTEGER NOT NULL
)''',
    '''
CREATE TABLE reminders (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  medicine_id INTEGER NOT NULL REFERENCES medicines(id) ON DELETE RESTRICT,
  hour INTEGER NOT NULL CHECK (hour BETWEEN 0 AND 23),
  minute INTEGER NOT NULL CHECK (minute BETWEEN 0 AND 59),
  weekday_mask INTEGER NOT NULL CHECK (weekday_mask BETWEEN 1 AND 127),
  enabled INTEGER NOT NULL DEFAULT 1 CHECK (enabled IN (0,1)),
  deleted_at_utc INTEGER,
  version INTEGER NOT NULL DEFAULT 1,
  created_at_utc INTEGER NOT NULL,
  updated_at_utc INTEGER NOT NULL
)''',
    // Decision D13: UNIQUE includes reminder_version so that editing a reminder
    // can create today's new-version dose even if an older-version row for
    // today already exists. Duplicates within one version are still impossible.
    '''
CREATE TABLE dose_logs (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  reminder_id INTEGER NOT NULL REFERENCES reminders(id) ON DELETE RESTRICT,
  reminder_version INTEGER NOT NULL,
  local_date TEXT NOT NULL,
  scheduled_at_utc INTEGER NOT NULL,
  name_snapshot TEXT NOT NULL,
  dose_snapshot TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'pending'
    CHECK (status IN ('pending','taken','skipped')),
  taken_at_utc INTEGER,
  snoozed_until_utc INTEGER,
  snooze_count INTEGER NOT NULL DEFAULT 0,
  reminder_state TEXT NOT NULL DEFAULT 'unscheduled'
    CHECK (reminder_state IN ('unscheduled','scheduled','failed','cancelled')),
  last_error TEXT,
  updated_at_utc INTEGER NOT NULL,
  UNIQUE (reminder_id, reminder_version, local_date),
  CHECK ((status = 'taken') = (taken_at_utc IS NOT NULL))
)''',
    'CREATE INDEX idx_dose_scheduled ON dose_logs (scheduled_at_utc)',
    'CREATE INDEX idx_dose_status ON dose_logs (status, scheduled_at_utc)',
    '''
CREATE TABLE app_metadata (
  key TEXT PRIMARY KEY,
  value TEXT NOT NULL
)''',
  ];
}
