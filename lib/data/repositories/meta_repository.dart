import '../database/database_service.dart';

/// Keys stored in app_metadata. Non-sensitive settings only.
class MetaKeys {
  /// 'exact' or 'inexact': the mode future notifications were scheduled with.
  static const String scheduleMode = 'schedule_mode';

  /// '1' when notifications may show the medicine name (default: generic text).
  static const String showNames = 'show_names';

  /// Local date key (YYYY-MM-DD) the horizon covered at the last top-up,
  /// or '' when there were no active reminders.
  static const String horizonThrough = 'horizon_through';
}

class MetaRepository {
  MetaRepository(this._service);

  final DatabaseService _service;

  Future<String?> get(String key) async {
    final db = await _service.database;
    final rows = await db.rawQuery('SELECT value FROM app_metadata WHERE key = ?', [key]);
    return rows.isEmpty ? null : rows.first['value'] as String;
  }

  Future<void> set(String key, String value) async {
    final db = await _service.database;
    await db.rawInsert(
      'INSERT OR REPLACE INTO app_metadata (key, value) VALUES (?, ?)',
      [key, value],
    );
  }
}
