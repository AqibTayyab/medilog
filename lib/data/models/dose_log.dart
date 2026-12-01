import '../../core/constants.dart';

/// Stored status. "Snoozed" and "Overdue" are NOT stored statuses.
enum DoseStatus { pending, taken, skipped }

/// What we intended for the OS scheduler. SQLite and Android's scheduler share
/// no transaction, so this records intent and reconciliation fixes drift.
enum ReminderState { unscheduled, scheduled, failed, cancelled }

/// One reminder on one date.
class DoseLog {
  const DoseLog({
    required this.id,
    required this.reminderId,
    required this.reminderVersion,
    required this.localDate,
    required this.scheduledAtUtc,
    required this.nameSnapshot,
    required this.doseSnapshot,
    required this.status,
    required this.takenAtUtc,
    required this.snoozedUntilUtc,
    required this.snoozeCount,
    required this.reminderState,
    required this.lastError,
    required this.updatedAtUtc,
  });

  final int id;
  final int reminderId;
  final int reminderVersion;
  final String localDate;
  final int scheduledAtUtc;
  final String nameSnapshot;
  final String doseSnapshot;
  final DoseStatus status;
  final int? takenAtUtc;
  final int? snoozedUntilUtc;
  final int snoozeCount;
  final ReminderState reminderState;
  final String? lastError;
  final int updatedAtUtc;

  factory DoseLog.fromMap(Map<String, Object?> m) => DoseLog(
        id: m['id'] as int,
        reminderId: m['reminder_id'] as int,
        reminderVersion: m['reminder_version'] as int,
        localDate: m['local_date'] as String,
        scheduledAtUtc: m['scheduled_at_utc'] as int,
        nameSnapshot: m['name_snapshot'] as String,
        doseSnapshot: m['dose_snapshot'] as String,
        status: DoseStatus.values.byName(m['status'] as String),
        takenAtUtc: m['taken_at_utc'] as int?,
        snoozedUntilUtc: m['snoozed_until_utc'] as int?,
        snoozeCount: m['snooze_count'] as int,
        reminderState: ReminderState.values.byName(m['reminder_state'] as String),
        lastError: m['last_error'] as String?,
        updatedAtUtc: m['updated_at_utc'] as int,
      );
}

/// Display-only state shown on cards. Derived, never stored.
enum DoseDisplay { upcoming, pending, snoozed, taken, skipped, overdue }

/// Derives what the UI shows for a dose.
///
/// Overdue means "pending and the scheduled time passed more than
/// [kOverdueAfter] ago". It is NOT proof that a dose was missed.
DoseDisplay displayStateOf(DoseLog dose, int nowMs) {
  switch (dose.status) {
    case DoseStatus.taken:
      return DoseDisplay.taken;
    case DoseStatus.skipped:
      return DoseDisplay.skipped;
    case DoseStatus.pending:
      final snoozedUntil = dose.snoozedUntilUtc;
      if (snoozedUntil != null && snoozedUntil > nowMs) return DoseDisplay.snoozed;
      if (dose.scheduledAtUtc > nowMs) return DoseDisplay.upcoming;
      if (nowMs - dose.scheduledAtUtc > kOverdueAfter.inMilliseconds) {
        return DoseDisplay.overdue;
      }
      return DoseDisplay.pending;
  }
}
