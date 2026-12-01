import 'package:flutter/foundation.dart';

import '../../app/bootstrap.dart';
import '../../application/scheduling_status.dart';

class SettingsViewModel extends ChangeNotifier {
  SettingsViewModel(this._deps) {
    _deps.refresh.addListener(load);
  }

  final AppDependencies _deps;

  SchedulingStatus? _status;
  bool _showNames = false;
  bool _busy = false;
  String? _error;
  bool _disposed = false;

  SchedulingStatus? get status => _status;
  bool get showNames => _showNames;
  bool get busy => _busy;
  String? get error => _error;

  Future<void> load() async {
    if (_disposed) return;
    try {
      _status = await _deps.reminderCoordinator.schedulingStatus();
      _showNames = await _deps.reminderCoordinator.showNamesInNotifications();
      _error = null;
    } catch (_) {
      _error = 'Could not read settings (database error).';
    }
    if (!_disposed) notifyListeners();
  }

  Future<void> _run(Future<void> Function() body) async {
    _busy = true;
    notifyListeners();
    try {
      await body();
    } catch (_) {
      _error = 'That did not work. Try again.';
    }
    _busy = false;
    await load();
    _deps.refresh.bump();
  }

  Future<void> requestNotifications() => _run(() async {
        await _deps.gateway.requestNotificationsPermission();
        await _deps.horizon.ensureHorizon();
      });

  Future<void> openExactSettings() => _deps.gateway.openExactAlarmSettings();

  Future<void> rescheduleNow() => _run(() async {
        await _deps.horizon.ensureHorizon();
      });

  Future<void> setShowNames(bool value) => _run(() async {
        await _deps.reminderCoordinator.setShowNamesInNotifications(value);
      });

  Future<void> resetAll() => _run(() async {
        await _deps.reminderCoordinator.resetAllData();
      });

  @override
  void dispose() {
    _disposed = true;
    _deps.refresh.removeListener(load);
    super.dispose();
  }
}
