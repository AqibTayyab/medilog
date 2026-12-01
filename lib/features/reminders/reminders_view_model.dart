import 'package:flutter/foundation.dart';

import '../../app/bootstrap.dart';
import '../../application/dose_coordinator.dart';
import '../../application/reminder_coordinator.dart';
import '../../application/scheduling_status.dart';
import '../../core/time_utils.dart';
import '../../data/models/dose_log.dart';
import '../../data/models/reminder.dart';

/// One card on the Reminders screen.
class ReminderCardData {
  const ReminderCardData({required this.reminder, required this.today});

  final ReminderWithMedicine reminder;

  /// Today's dose row for the current reminder version, if one exists.
  final DoseLog? today;
}

class RemindersViewModel extends ChangeNotifier {
  RemindersViewModel(this._deps) {
    _deps.refresh.addListener(load);
  }

  final AppDependencies _deps;

  List<ReminderCardData> _items = const [];
  SchedulingStatus? _status;
  bool _loading = true;
  String? _error;
  bool _disposed = false;

  List<ReminderCardData> get items => _items;
  SchedulingStatus? get status => _status;
  bool get loading => _loading;
  String? get error => _error;

  Future<void> load() async {
    if (_disposed) return;
    try {
      final now = _deps.clock.now();
      final reminders = await _deps.reminders.listForUi();
      final todayRows = await _deps.doses.forLocalDate(localDateKey(now));
      final byReminder = <int, DoseLog>{};
      for (final d in todayRows) {
        final current = byReminder[d.reminderId];
        if (current == null || d.reminderVersion > current.reminderVersion) {
          byReminder[d.reminderId] = d;
        }
      }
      _items = [
        for (final r in reminders)
          ReminderCardData(
            reminder: r,
            today: () {
              final row = byReminder[r.id];
              return (row != null && row.reminderVersion == r.reminder.version) ? row : null;
            }(),
          ),
      ];
      _status = await _deps.reminderCoordinator.schedulingStatus();
      _error = null;
    } catch (_) {
      _error = 'Could not load reminders (database error).';
    }
    _loading = false;
    if (!_disposed) notifyListeners();
  }

  Future<SaveOutcome> setEnabled(ReminderCardData item, bool enabled) async {
    final outcome = await _deps.reminderCoordinator.setReminderEnabled(item.reminder.id, enabled);
    await load();
    return outcome;
  }

  Future<DoseActionResult> taken(int doseId) async {
    final r = await _deps.doseCoordinator.takenDose(doseId);
    await load();
    return r;
  }

  Future<DoseActionResult> skip(int doseId) async {
    final r = await _deps.doseCoordinator.skipDose(doseId);
    await load();
    return r;
  }

  Future<DoseActionResult> undo(int doseId) async {
    final r = await _deps.doseCoordinator.undoDose(doseId);
    await load();
    return r;
  }

  Future<void> requestNotificationPermission() async {
    await _deps.gateway.requestNotificationsPermission();
    await rescheduleNow();
  }

  Future<void> openExactSettings() => _deps.gateway.openExactAlarmSettings();

  Future<void> rescheduleNow() async {
    try {
      await _deps.horizon.ensureHorizon();
    } catch (_) {
      // Status banner will show remaining problems.
    }
    await load();
  }

  @override
  void dispose() {
    _disposed = true;
    _deps.refresh.removeListener(load);
    super.dispose();
  }
}
