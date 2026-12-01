import 'package:flutter/foundation.dart';

import '../../app/bootstrap.dart';
import '../../application/dose_coordinator.dart';
import '../../core/time_utils.dart';
import '../../data/models/dose_log.dart';
import '../../data/models/medicine.dart';

class HistoryViewModel extends ChangeNotifier {
  HistoryViewModel(this._deps) {
    _deps.refresh.addListener(load);
  }

  static const int _pageSize = 200;

  final AppDependencies _deps;

  List<DoseLog> _rows = const [];
  List<Medicine> _medicines = const [];
  DateTime? _date;
  int? _medicineId;
  int _limit = _pageSize;
  bool _loading = true;
  String? _error;
  bool _disposed = false;

  List<DoseLog> get rows => _rows;
  List<Medicine> get medicines => _medicines;
  DateTime? get date => _date;
  int? get medicineId => _medicineId;
  bool get loading => _loading;
  String? get error => _error;
  bool get mayHaveMore => _rows.length >= _limit;

  String? get medicineFilterName {
    for (final m in _medicines) {
      if (m.id == _medicineId) return m.name;
    }
    return null;
  }

  Future<void> load() async {
    if (_disposed) return;
    try {
      _medicines = [for (final s in await _deps.medicines.list(includeArchived: true)) s.medicine];
      _rows = await _deps.doses.history(
        nowMs: toEpochMs(_deps.clock.now()),
        localDate: _date == null ? null : localDateKey(_date!),
        medicineId: _medicineId,
        limit: _limit,
      );
      _error = null;
    } catch (_) {
      _error = 'Could not load history (database error).';
    }
    _loading = false;
    if (!_disposed) notifyListeners();
  }

  Future<void> setDate(DateTime? date) {
    _date = date;
    _limit = _pageSize;
    return load();
  }

  Future<void> setMedicine(int? id) {
    _medicineId = id;
    _limit = _pageSize;
    return load();
  }

  Future<void> showMore() {
    _limit += _pageSize;
    return load();
  }

  Future<DoseActionResult> undo(int doseId) async {
    final r = await _deps.doseCoordinator.undoDose(doseId);
    _deps.refresh.bump();
    return r;
  }

  @override
  void dispose() {
    _disposed = true;
    _deps.refresh.removeListener(load);
    super.dispose();
  }
}
