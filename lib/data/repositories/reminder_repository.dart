import '../database/database_service.dart';
import '../models/reminder.dart';

class ReminderRepository {
  ReminderRepository(this._service);

  final DatabaseService _service;

  static const String _joinSelect = '''
SELECT r.id AS r_id, r.medicine_id, r.hour, r.minute, r.weekday_mask, r.enabled,
       r.deleted_at_utc, r.version,
       m.name AS m_name, m.dose_text AS m_dose, m.archived AS m_archived
FROM reminders r JOIN medicines m ON m.id = r.medicine_id''';

  static const String _order =
      'ORDER BY r.hour ASC, r.minute ASC, m.name COLLATE NOCASE ASC, r.id ASC';

  Future<int> insert({
    required int medicineId,
    required int hour,
    required int minute,
    required int weekdayMask,
    required bool enabled,
    required int nowMs,
  }) async {
    final db = await _service.database;
    return db.rawInsert(
      'INSERT INTO reminders (medicine_id, hour, minute, weekday_mask, enabled, version, created_at_utc, updated_at_utc) '
      'VALUES (?, ?, ?, ?, ?, 1, ?, ?)',
      [medicineId, hour, minute, weekdayMask, enabled ? 1 : 0, nowMs, nowMs],
    );
  }

  Future<Reminder?> getById(int id) async {
    final db = await _service.database;
    final rows = await db.rawQuery('SELECT * FROM reminders WHERE id = ?', [id]);
    return rows.isEmpty ? null : Reminder.fromMap(rows.first);
  }

  /// Reminders shown in the list: not deleted, medicine not archived.
  /// Disabled reminders are included (they stay in place, switched off).
  Future<List<ReminderWithMedicine>> listForUi() async {
    final db = await _service.database;
    final rows = await db.rawQuery(
      '$_joinSelect WHERE r.deleted_at_utc IS NULL AND m.archived = 0 $_order',
    );
    return rows.map(ReminderWithMedicine.fromMap).toList();
  }

  /// Reminders that should currently produce notifications.
  Future<List<ReminderWithMedicine>> listActiveForScheduling() async {
    final db = await _service.database;
    final rows = await db.rawQuery(
      '$_joinSelect WHERE r.enabled = 1 AND r.deleted_at_utc IS NULL AND m.archived = 0 $_order',
    );
    return rows.map(ReminderWithMedicine.fromMap).toList();
  }

  /// Another live reminder for the same medicine at the same time whose
  /// weekdays overlap [mask]. Returns its mask, or null if none.
  Future<int?> findOverlappingMask({
    required int medicineId,
    required int hour,
    required int minute,
    required int mask,
    int? excludingId,
  }) async {
    final db = await _service.database;
    final rows = await db.rawQuery(
      'SELECT weekday_mask FROM reminders '
      'WHERE medicine_id = ? AND hour = ? AND minute = ? AND deleted_at_utc IS NULL AND id <> ?',
      [medicineId, hour, minute, excludingId ?? -1],
    );
    for (final r in rows) {
      final other = r['weekday_mask'] as int;
      if ((other & mask) != 0) return other;
    }
    return null;
  }

  /// Changing time or weekdays bumps [version]; future doses are regenerated.
  Future<void> update({
    required int id,
    required int hour,
    required int minute,
    required int weekdayMask,
    required bool enabled,
    required int nowMs,
  }) async {
    final db = await _service.database;
    await db.rawUpdate(
      'UPDATE reminders SET hour = ?, minute = ?, weekday_mask = ?, enabled = ?, '
      'version = version + 1, updated_at_utc = ? WHERE id = ?',
      [hour, minute, weekdayMask, enabled ? 1 : 0, nowMs, id],
    );
  }

  Future<void> setEnabled({
    required int id,
    required bool enabled,
    required int nowMs,
  }) async {
    final db = await _service.database;
    await db.rawUpdate(
      'UPDATE reminders SET enabled = ?, updated_at_utc = ? WHERE id = ?',
      [enabled ? 1 : 0, nowMs, id],
    );
  }

  /// Soft delete: history keeps pointing at the row.
  Future<void> softDelete({required int id, required int nowMs}) async {
    final db = await _service.database;
    await db.rawUpdate(
      'UPDATE reminders SET deleted_at_utc = ?, enabled = 0, updated_at_utc = ? WHERE id = ?',
      [nowMs, nowMs, id],
    );
  }
}
