import '../core/clock.dart';
import '../core/time_utils.dart';
import '../core/validation.dart';
import '../data/database/database_service.dart';
import '../data/models/medicine.dart';
import '../data/repositories/dose_repository.dart';
import '../data/repositories/medicine_repository.dart';
import '../data/repositories/meta_repository.dart';
import '../data/repositories/reminder_repository.dart';
import '../services/notification_gateway.dart';
import 'horizon_service.dart';
import 'scheduling_status.dart';

class MedicineInput {
  const MedicineInput({required this.name, required this.doseText, required this.notes});

  final String name;
  final String doseText;
  final String notes;
}

class ReminderInput {
  const ReminderInput({
    required this.medicineId,
    required this.hour,
    required this.minute,
    required this.weekdayMask,
    required this.enabled,
  });

  final int medicineId;
  final int hour;
  final int minute;
  final int weekdayMask;
  final bool enabled;
}

/// Result of saving a reminder. "Saved" and "scheduled" are different facts:
/// the UI never shows plain success when scheduling failed.
class SaveOutcome {
  const SaveOutcome({required this.id, required this.scheduled, this.error});

  final int id;
  final bool scheduled;
  final String? error;
}

/// Medicine and reminder use-cases. Business rules live here (and in
/// DoseCoordinator), never in widgets.
///
/// Pattern: change the database, then call HorizonService.ensureHorizon(),
/// which cancels obsolete notifications, regenerates future doses and
/// schedules whatever is missing.
class ReminderCoordinator {
  ReminderCoordinator({
    required this.database,
    required this.medicines,
    required this.reminders,
    required this.doses,
    required this.meta,
    required this.gateway,
    required this.horizon,
    required this.clock,
  });

  final DatabaseService database;
  final MedicineRepository medicines;
  final ReminderRepository reminders;
  final DoseRepository doses;
  final MetaRepository meta;
  final NotificationGateway gateway;
  final HorizonService horizon;
  final Clock clock;

  int get _nowMs => toEpochMs(clock.now());

  // -------------------------------------------------------------- medicines

  void _validateMedicine(MedicineInput i) {
    final problem = validateMedicineName(i.name) ??
        validateDoseText(i.doseText) ??
        validateNotes(i.notes);
    if (problem != null) throw ValidationException(problem);
  }

  Future<int> createMedicine(MedicineInput input) async {
    _validateMedicine(input);
    return medicines.insert(
      name: input.name,
      doseText: input.doseText,
      notes: input.notes,
      nowMs: _nowMs,
    );
  }

  Future<void> updateMedicine(int id, MedicineInput input) async {
    _validateMedicine(input);
    final nowMs = _nowMs;
    await medicines.update(
      id: id,
      name: input.name,
      doseText: input.doseText,
      notes: input.notes,
      nowMs: nowMs,
    );
    // Snapshots of FUTURE pending doses follow the rename; history keeps the
    // name the dose had when it happened.
    await doses.refreshSnapshotsForMedicine(
      medicineId: id,
      name: input.name.trim(),
      doseText: input.doseText.trim(),
      nowMs: nowMs,
    );
    await horizon.ensureHorizon();
  }

  Future<void> archiveMedicine(int id) async {
    await medicines.setArchived(id: id, archived: true, nowMs: _nowMs);
    await horizon.ensureHorizon();
  }

  Future<void> unarchiveMedicine(int id) async {
    await medicines.setArchived(id: id, archived: false, nowMs: _nowMs);
    await horizon.ensureHorizon();
  }

  /// Confirmed permanent deletion: cancel notifications first, then delete
  /// doses, reminders and the medicine in one transaction.
  Future<void> deleteMedicinePermanently(int id) async {
    for (final doseId in await doses.notifiableIdsForMedicine(id, _nowMs)) {
      try {
        await gateway.cancelDose(doseId);
      } catch (e) {
        logSafe('cancel failed', e);
      }
    }
    await medicines.deletePermanently(id);
    await horizon.ensureHorizon();
  }

  // -------------------------------------------------------------- reminders

  Future<void> _validateReminder(ReminderInput i, {int? excludingId}) async {
    if (i.hour < 0 || i.hour > 23 || i.minute < 0 || i.minute > 59) {
      throw const ValidationException('Choose a valid time');
    }
    if (i.weekdayMask < 1 || i.weekdayMask > kAllWeekdaysMask) {
      throw const ValidationException('Choose at least one weekday');
    }
    final medicine = await medicines.getById(i.medicineId);
    if (medicine == null) {
      throw const ValidationException('That medicine no longer exists');
    }
    if (medicine.archived) {
      throw const ValidationException('Unarchive this medicine before adding reminders');
    }
    final overlap = await reminders.findOverlappingMask(
      medicineId: i.medicineId,
      hour: i.hour,
      minute: i.minute,
      mask: i.weekdayMask,
      excludingId: excludingId,
    );
    if (overlap != null) {
      throw ValidationException(
        overlap == i.weekdayMask
            ? 'This medicine already has a reminder at this time on the same days'
            : 'This medicine already has a reminder at this time on some of the same days',
      );
    }
  }

  Future<SaveOutcome> _afterReminderSaved(int id, bool enabled) async {
    if (!enabled) {
      await horizon.ensureHorizon();
      return SaveOutcome(id: id, scheduled: true);
    }
    // Ask for notification permission when it matters, not at first launch.
    var allowed = await gateway.notificationsEnabled();
    if (!allowed) allowed = await gateway.requestNotificationsPermission();
    final report = await horizon.ensureHorizon();
    final ok = report.failed == 0 && allowed;
    return SaveOutcome(
      id: id,
      scheduled: ok,
      error: ok
          ? null
          : (allowed ? 'Scheduling failed (${report.firstError ?? 'unknown'})' : 'Notifications are not allowed'),
    );
  }

  Future<SaveOutcome> createReminder(ReminderInput input) async {
    await _validateReminder(input);
    final id = await reminders.insert(
      medicineId: input.medicineId,
      hour: input.hour,
      minute: input.minute,
      weekdayMask: input.weekdayMask,
      enabled: input.enabled,
      nowMs: _nowMs,
    );
    return _afterReminderSaved(id, input.enabled);
  }

  Future<SaveOutcome> updateReminder(int id, ReminderInput input) async {
    await _validateReminder(input, excludingId: id);
    await reminders.update(
      id: id,
      hour: input.hour,
      minute: input.minute,
      weekdayMask: input.weekdayMask,
      enabled: input.enabled,
      nowMs: _nowMs,
    );
    return _afterReminderSaved(id, input.enabled);
  }

  Future<SaveOutcome> setReminderEnabled(int id, bool enabled) async {
    await reminders.setEnabled(id: id, enabled: enabled, nowMs: _nowMs);
    return _afterReminderSaved(id, enabled);
  }

  /// Soft delete: future alerts stop, history stays.
  Future<void> deleteReminder(int id) async {
    await reminders.softDelete(id: id, nowMs: _nowMs);
    await horizon.ensureHorizon();
  }

  // ----------------------------------------------------- status and privacy

  Future<SchedulingStatus> schedulingStatus() async {
    final nowMs = _nowMs;
    final through = await meta.get(MetaKeys.horizonThrough);
    return SchedulingStatus(
      notificationsEnabled: await gateway.notificationsEnabled(),
      exactAllowed: await gateway.canScheduleExact(),
      horizonThrough: (through == null || through.isEmpty) ? null : parseLocalDateKey(through),
      failedCount: await doses.failedCount(nowMs),
      activeReminders: (await reminders.listActiveForScheduling()).length,
    );
  }

  Future<bool> showNamesInNotifications() async =>
      (await meta.get(MetaKeys.showNames)) == '1';

  /// Changing the privacy setting re-registers future notifications so their
  /// text matches.
  Future<void> setShowNamesInNotifications(bool value) async {
    await meta.set(MetaKeys.showNames, value ? '1' : '0');
    await doses.markFutureUnscheduled(_nowMs);
    await horizon.ensureHorizon();
  }

  /// Confirmed reset: cancel every notification first, then clear the database.
  Future<void> resetAllData() async {
    await gateway.cancelAll();
    await database.wipeAll();
  }

  Future<List<Medicine>> activeMedicines() async =>
      [for (final s in await medicines.list()) s.medicine];
}
