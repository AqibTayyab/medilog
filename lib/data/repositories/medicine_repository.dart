import '../database/database_service.dart';
import '../models/medicine.dart';

class MedicineRepository {
  MedicineRepository(this._service);

  final DatabaseService _service;

  Future<int> insert({
    required String name,
    required String doseText,
    required String notes,
    required int nowMs,
  }) async {
    final db = await _service.database;
    return db.rawInsert(
      'INSERT INTO medicines (name, dose_text, notes, archived, created_at_utc, updated_at_utc) '
      'VALUES (?, ?, ?, 0, ?, ?)',
      [name.trim(), doseText.trim(), notes.trim(), nowMs, nowMs],
    );
  }

  Future<void> update({
    required int id,
    required String name,
    required String doseText,
    required String notes,
    required int nowMs,
  }) async {
    final db = await _service.database;
    await db.rawUpdate(
      'UPDATE medicines SET name = ?, dose_text = ?, notes = ?, updated_at_utc = ? WHERE id = ?',
      [name.trim(), doseText.trim(), notes.trim(), nowMs, id],
    );
  }

  Future<Medicine?> getById(int id) async {
    final db = await _service.database;
    final rows = await db.rawQuery('SELECT * FROM medicines WHERE id = ?', [id]);
    return rows.isEmpty ? null : Medicine.fromMap(rows.first);
  }

  /// Escapes LIKE wildcards so a search for "50%" matches literally.
  static String _escapeLike(String s) =>
      s.replaceAll(r'\', r'\\').replaceAll('%', r'\%').replaceAll('_', r'\_');

  Future<List<MedicineSummary>> list({
    String query = '',
    bool includeArchived = false,
  }) async {
    final db = await _service.database;
    final where = <String>[];
    final args = <Object?>[];
    if (!includeArchived) where.add('m.archived = 0');
    final q = query.trim();
    if (q.isNotEmpty) {
      where.add("m.name LIKE ? ESCAPE '\\'");
      args.add('%${_escapeLike(q)}%');
    }
    final rows = await db.rawQuery(
      'SELECT m.*, '
      '(SELECT COUNT(*) FROM reminders r WHERE r.medicine_id = m.id AND r.deleted_at_utc IS NULL) AS reminder_count '
      'FROM medicines m '
      '${where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}'} '
      'ORDER BY m.archived ASC, m.name COLLATE NOCASE ASC',
      args,
    );
    return [
      for (final r in rows)
        MedicineSummary(
          medicine: Medicine.fromMap(r),
          reminderCount: r['reminder_count'] as int,
        ),
    ];
  }

  /// Archiving also switches off the medicine's reminders. History stays.
  /// Unarchiving does NOT switch reminders back on; the user does that.
  Future<void> setArchived({
    required int id,
    required bool archived,
    required int nowMs,
  }) async {
    final db = await _service.database;
    await db.transaction((txn) async {
      await txn.rawUpdate(
        'UPDATE medicines SET archived = ?, updated_at_utc = ? WHERE id = ?',
        [archived ? 1 : 0, nowMs, id],
      );
      if (archived) {
        await txn.rawUpdate(
          'UPDATE reminders SET enabled = 0, updated_at_utc = ? WHERE medicine_id = ?',
          [nowMs, id],
        );
      }
    });
  }

  /// Permanent deletion: doses, then reminders, then the medicine, in one
  /// transaction (foreign keys are RESTRICT). Main isolate only.
  Future<void> deletePermanently(int id) async {
    final db = await _service.database;
    await db.transaction((txn) async {
      await txn.rawDelete(
        'DELETE FROM dose_logs WHERE reminder_id IN '
        '(SELECT id FROM reminders WHERE medicine_id = ?)',
        [id],
      );
      await txn.rawDelete('DELETE FROM reminders WHERE medicine_id = ?', [id]);
      await txn.rawDelete('DELETE FROM medicines WHERE id = ?', [id]);
    });
  }
}
