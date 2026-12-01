import '../database/database_service.dart';
import '../models/dose_log.dart';

/// All dose_logs access. Status changes are ONLY made by the conditional
/// single-statement updates below (blueprint section 10), which makes them safe
/// when the app and the notification-action isolate run at the same time.
/// Each returns the number of rows changed: 0 means "already handled".
class DoseRepository {
  DoseRepository(this._service);

  final DatabaseService _service;

  // ---------------------------------------------------------------- inserts

  /// Creates the dose row if (reminder, version, date) does not exist yet.
  /// The return value of an ignored insert is unreliable, so it is not exposed.
  Future<void> insertIgnore({
    required int reminderId,
    required int reminderVersion,
    required String localDate,
    required int scheduledAtUtc,
    required String nameSnapshot,
    required String doseSnapshot,
    required int nowMs,
  }) async {
    final db = await _service.database;
    await db.rawInsert(
      'INSERT OR IGNORE INTO dose_logs '
      '(reminder_id, reminder_version, local_date, scheduled_at_utc, name_snapshot, '
      'dose_snapshot, status, snooze_count, reminder_state, updated_at_utc) '
      "VALUES (?, ?, ?, ?, ?, ?, 'pending', 0, 'unscheduled', ?)",
      [reminderId, reminderVersion, localDate, scheduledAtUtc, nameSnapshot, doseSnapshot, nowMs],
    );
  }

  // ------------------------------------------------------------------ reads

  Future<DoseLog?> getById(int id) async {
    final db = await _service.database;
    final rows = await db.rawQuery('SELECT * FROM dose_logs WHERE id = ?', [id]);
    return rows.isEmpty ? null : DoseLog.fromMap(rows.first);
  }

  Future<List<DoseLog>> forLocalDate(String localDate) async {
    final db = await _service.database;
    final rows = await db.rawQuery(
      'SELECT * FROM dose_logs WHERE local_date = ? ORDER BY scheduled_at_utc ASC',
      [localDate],
    );
    return rows.map(DoseLog.fromMap).toList();
  }

  /// All rows (any status) of one reminder version from [fromLocalDate] on.
  Future<List<DoseLog>> rowsFromDate({
    required int reminderId,
    required int reminderVersion,
    required String fromLocalDate,
  }) async {
    final db = await _service.database;
    final rows = await db.rawQuery(
      'SELECT * FROM dose_logs WHERE reminder_id = ? AND reminder_version = ? AND local_date >= ?',
      [reminderId, reminderVersion, fromLocalDate],
    );
    return rows.map(DoseLog.fromMap).toList();
  }

  /// Earliest pending dose of the same medicine (any of its active reminders)
  /// scheduled after [afterMs]. Used by the next-dose boundary rule.
  Future<int?> nextScheduledAfter({
    required int medicineId,
    required int afterMs,
  }) async {
    final db = await _service.database;
    final rows = await db.rawQuery(
      'SELECT MIN(d.scheduled_at_utc) AS next_at FROM dose_logs d '
      'JOIN reminders r ON r.id = d.reminder_id '
      'WHERE r.medicine_id = ? AND r.enabled = 1 AND r.deleted_at_utc IS NULL '
      "AND d.reminder_version = r.version AND d.status = 'pending' "
      'AND d.scheduled_at_utc > ?',
      [medicineId, afterMs],
    );
    return rows.isEmpty ? null : rows.first['next_at'] as int?;
  }

  /// History: only occurrences whose scheduled time has passed (future
  /// pre-created rows stay hidden), newest first.
  Future<List<DoseLog>> history({
    required int nowMs,
    String? localDate,
    int? medicineId,
    required int limit,
  }) async {
    final db = await _service.database;
    final where = <String>['d.scheduled_at_utc <= ?'];
    final args = <Object?>[nowMs];
    if (localDate != null) {
      where.add('d.local_date = ?');
      args.add(localDate);
    }
    if (medicineId != null) {
      where.add('r.medicine_id = ?');
      args.add(medicineId);
    }
    args.add(limit);
    final rows = await db.rawQuery(
      'SELECT d.* FROM dose_logs d JOIN reminders r ON r.id = d.reminder_id '
      'WHERE ${where.join(' AND ')} ORDER BY d.scheduled_at_utc DESC LIMIT ?',
      args,
    );
    return rows.map(DoseLog.fromMap).toList();
  }

  Future<int> failedCount(int nowMs) async {
    final db = await _service.database;
    final rows = await db.rawQuery(
      'SELECT COUNT(*) AS c FROM dose_logs '
      "WHERE status = 'pending' AND scheduled_at_utc > ? AND reminder_state = 'failed'",
      [nowMs],
    );
    return rows.first['c'] as int;
  }

  // ---------------------------------------- the ONLY status-changing updates

  /// Taken: keeps the FIRST confirmation time (no-op if already handled).
  Future<int> markTaken(int id, int nowMs) async {
    final db = await _service.database;
    return db.rawUpdate(
      "UPDATE dose_logs SET status = 'taken', taken_at_utc = ?, snoozed_until_utc = NULL, "
      "updated_at_utc = ? WHERE id = ? AND status = 'pending'",
      [nowMs, nowMs, id],
    );
  }

  /// Snooze: ignored while a snooze is still outstanding.
  Future<int> snooze({
    required int id,
    required int untilMs,
    required int nowMs,
  }) async {
    final db = await _service.database;
    return db.rawUpdate(
      'UPDATE dose_logs SET snoozed_until_utc = ?, snooze_count = snooze_count + 1, '
      "updated_at_utc = ? WHERE id = ? AND status = 'pending' "
      'AND (snoozed_until_utc IS NULL OR snoozed_until_utc <= ?)',
      [untilMs, nowMs, id, nowMs],
    );
  }

  /// In-app skip. MediLog never advises skipping a dose.
  Future<int> skip(int id, int nowMs) async {
    final db = await _service.database;
    return db.rawUpdate(
      "UPDATE dose_logs SET status = 'skipped', snoozed_until_utc = NULL, "
      "updated_at_utc = ? WHERE id = ? AND status = 'pending'",
      [nowMs, id],
    );
  }

  /// Undo (correction). Clears the confirmation time; sends no new alert by
  /// itself. reminder_state is reset so reconciliation can restore a future
  /// notification that was cancelled when the dose was marked.
  Future<int> undo(int id, int nowMs) async {
    final db = await _service.database;
    return db.rawUpdate(
      "UPDATE dose_logs SET status = 'pending', taken_at_utc = NULL, "
      "reminder_state = 'unscheduled', updated_at_utc = ? "
      "WHERE id = ? AND status IN ('taken','skipped')",
      [nowMs, id],
    );
  }

  /// Reverts a snooze whose notification could not be scheduled, so the dose
  /// never shows a false "Snoozed" state.
  Future<void> revertSnooze({
    required int id,
    required int untilMs,
    required int nowMs,
    required String error,
  }) async {
    final db = await _service.database;
    await db.rawUpdate(
      'UPDATE dose_logs SET snoozed_until_utc = NULL, snooze_count = MAX(snooze_count - 1, 0), '
      'last_error = ?, updated_at_utc = ? WHERE id = ? AND snoozed_until_utc = ?',
      [error, nowMs, id, untilMs],
    );
  }

  Future<void> clearSnooze(int id, int nowMs) async {
    final db = await _service.database;
    await db.rawUpdate(
      'UPDATE dose_logs SET snoozed_until_utc = NULL, updated_at_utc = ? WHERE id = ?',
      [nowMs, id],
    );
  }

  // ------------------------------------- scheduling bookkeeping / reconcile

  Future<void> setReminderState({
    required int id,
    required ReminderState state,
    String? error,
    required int nowMs,
  }) async {
    final db = await _service.database;
    await db.rawUpdate(
      'UPDATE dose_logs SET reminder_state = ?, last_error = ?, updated_at_utc = ? WHERE id = ?',
      [state.name, error, nowMs, id],
    );
  }

  /// Moves a pending dose to a new instant (timezone or clock change).
  Future<void> reschedule({
    required int id,
    required int scheduledAtUtc,
    required int nowMs,
  }) async {
    final db = await _service.database;
    await db.rawUpdate(
      "UPDATE dose_logs SET scheduled_at_utc = ?, reminder_state = 'unscheduled', "
      "updated_at_utc = ? WHERE id = ? AND status = 'pending'",
      [scheduledAtUtc, nowMs, id],
    );
  }

  Future<void> markFutureUnscheduled(int nowMs) async {
    final db = await _service.database;
    await db.rawUpdate(
      "UPDATE dose_logs SET reminder_state = 'unscheduled', updated_at_utc = ? "
      "WHERE status = 'pending' AND scheduled_at_utc > ?",
      [nowMs, nowMs],
    );
  }

  /// Renaming a medicine refreshes snapshots on FUTURE pending doses only.
  Future<void> refreshSnapshotsForMedicine({
    required int medicineId,
    required String name,
    required String doseText,
    required int nowMs,
  }) async {
    final db = await _service.database;
    await db.rawUpdate(
      "UPDATE dose_logs SET name_snapshot = ?, dose_snapshot = ?, reminder_state = 'unscheduled', "
      "updated_at_utc = ? WHERE status = 'pending' AND scheduled_at_utc > ? "
      'AND reminder_id IN (SELECT id FROM reminders WHERE medicine_id = ?)',
      [name, doseText, nowMs, nowMs, medicineId],
    );
  }

  /// Future pending doses the OS should know about but does not.
  Future<List<DoseLog>> futureNeedingSchedule(int nowMs) async {
    final db = await _service.database;
    final rows = await db.rawQuery(
      "SELECT * FROM dose_logs WHERE status = 'pending' AND scheduled_at_utc > ? "
      "AND reminder_state <> 'scheduled' ORDER BY scheduled_at_utc ASC",
      [nowMs],
    );
    return rows.map(DoseLog.fromMap).toList();
  }

  /// Future pending doses we believe are scheduled (checked against the OS).
  Future<List<DoseLog>> futureMarkedScheduled(int nowMs) async {
    final db = await _service.database;
    final rows = await db.rawQuery(
      "SELECT * FROM dose_logs WHERE status = 'pending' AND scheduled_at_utc > ? "
      "AND reminder_state = 'scheduled'",
      [nowMs],
    );
    return rows.map(DoseLog.fromMap).toList();
  }

  /// Pending doses with an outstanding snooze.
  Future<List<DoseLog>> activeSnoozes(int nowMs) async {
    final db = await _service.database;
    final rows = await db.rawQuery(
      "SELECT * FROM dose_logs WHERE status = 'pending' AND snoozed_until_utc IS NOT NULL "
      'AND snoozed_until_utc > ?',
      [nowMs],
    );
    return rows.map(DoseLog.fromMap).toList();
  }

  static const String _inactiveCondition =
      '(r.enabled = 0 OR r.deleted_at_utc IS NOT NULL OR m.archived = 1 '
      'OR d.reminder_version <> r.version)';

  /// Future pending doses whose reminder was disabled, deleted, edited
  /// (version changed) or whose medicine was archived.
  Future<List<int>> futureIdsOfInactiveReminders(int nowMs) async {
    final db = await _service.database;
    final rows = await db.rawQuery(
      'SELECT d.id FROM dose_logs d JOIN reminders r ON r.id = d.reminder_id '
      'JOIN medicines m ON m.id = r.medicine_id '
      "WHERE d.status = 'pending' AND d.scheduled_at_utc > ? AND $_inactiveCondition",
      [nowMs],
    );
    return [for (final r in rows) r['id'] as int];
  }

  /// Outstanding snoozes belonging to inactive reminders.
  Future<List<int>> snoozedIdsOfInactiveReminders(int nowMs) async {
    final db = await _service.database;
    final rows = await db.rawQuery(
      'SELECT d.id FROM dose_logs d JOIN reminders r ON r.id = d.reminder_id '
      'JOIN medicines m ON m.id = r.medicine_id '
      "WHERE d.status = 'pending' AND d.snoozed_until_utc IS NOT NULL "
      'AND d.snoozed_until_utc > ? AND ' + _inactiveCondition,
      [nowMs],
    );
    return [for (final r in rows) r['id'] as int];
  }

  /// Pending doses of a medicine that may still have notifications.
  Future<List<int>> notifiableIdsForMedicine(int medicineId, int nowMs) async {
    final db = await _service.database;
    final rows = await db.rawQuery(
      'SELECT d.id FROM dose_logs d JOIN reminders r ON r.id = d.reminder_id '
      "WHERE r.medicine_id = ? AND d.status = 'pending' "
      'AND (d.scheduled_at_utc > ? OR d.snoozed_until_utc > ?)',
      [medicineId, nowMs, nowMs],
    );
    return [for (final r in rows) r['id'] as int];
  }

  Future<void> deleteByIds(List<int> ids) async {
    if (ids.isEmpty) return;
    final db = await _service.database;
    final batch = db.batch();
    for (final id in ids) {
      batch.rawDelete("DELETE FROM dose_logs WHERE id = ? AND status = 'pending'", [id]);
    }
    await batch.commit(noResult: true);
  }
}
