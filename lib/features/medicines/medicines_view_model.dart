import 'package:flutter/foundation.dart';

import '../../app/bootstrap.dart';
import '../../data/models/medicine.dart';

class MedicinesViewModel extends ChangeNotifier {
  MedicinesViewModel(this._deps) {
    _deps.refresh.addListener(load);
  }

  final AppDependencies _deps;

  List<MedicineSummary> _items = const [];
  String _query = '';
  bool _showArchived = false;
  bool _loading = true;
  String? _error;
  bool _disposed = false;

  List<MedicineSummary> get items => _items;
  String get query => _query;
  bool get showArchived => _showArchived;
  bool get loading => _loading;
  String? get error => _error;

  Future<void> load() async {
    if (_disposed) return;
    try {
      _items = await _deps.medicines.list(query: _query, includeArchived: _showArchived);
      _error = null;
    } catch (_) {
      _error = 'Could not load medicines (database error).';
    }
    _loading = false;
    if (!_disposed) notifyListeners();
  }

  Future<void> setQuery(String value) {
    _query = value;
    return load();
  }

  Future<void> setShowArchived(bool value) {
    _showArchived = value;
    return load();
  }

  Future<void> archive(Medicine m) async {
    await _deps.reminderCoordinator.archiveMedicine(m.id);
    _deps.refresh.bump();
  }

  Future<void> unarchive(Medicine m) async {
    await _deps.reminderCoordinator.unarchiveMedicine(m.id);
    _deps.refresh.bump();
  }

  Future<void> deletePermanently(Medicine m) async {
    await _deps.reminderCoordinator.deleteMedicinePermanently(m.id);
    _deps.refresh.bump();
  }

  @override
  void dispose() {
    _disposed = true;
    _deps.refresh.removeListener(load);
    super.dispose();
  }
}
