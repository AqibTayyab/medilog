import 'dart:async';

import 'package:flutter/material.dart';

import '../features/history/history_page.dart';
import '../features/history/history_view_model.dart';
import '../features/medicines/medicines_page.dart';
import '../features/medicines/medicines_view_model.dart';
import '../features/reminders/reminders_page.dart';
import '../features/reminders/reminders_view_model.dart';
import '../features/settings/settings_page.dart';
import '../features/settings/settings_view_model.dart';
import 'bootstrap.dart';

/// Bottom navigation: Reminders, Medicines, History, Settings.
///
/// Also owns the foreground refresh policy. The notification-action isolate
/// writes to the same database but cannot call into this isolate, so the UI
/// tops up the horizon and reloads on resume, and reloads every few seconds
/// while visible.
class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.deps});

  final AppDependencies deps;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> with WidgetsBindingObserver {
  static const Duration _pollInterval = Duration(seconds: 10);

  late final RemindersViewModel _reminders;
  late final MedicinesViewModel _medicines;
  late final HistoryViewModel _history;
  late final SettingsViewModel _settings;
  Timer? _poll;
  int _index = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _reminders = RemindersViewModel(widget.deps);
    _medicines = MedicinesViewModel(widget.deps);
    _history = HistoryViewModel(widget.deps);
    _settings = SettingsViewModel(widget.deps);
    _onForeground();
  }

  Future<void> _onForeground() async {
    try {
      await widget.deps.horizon.ensureHorizon();
    } catch (_) {
      // The Reminders banner reports remaining scheduling problems.
    }
    widget.deps.refresh.bump();
    _poll?.cancel();
    _poll = Timer.periodic(_pollInterval, (_) => widget.deps.refresh.bump());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _onForeground();
    } else if (state == AppLifecycleState.paused) {
      _poll?.cancel();
      _poll = null;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _poll?.cancel();
    _reminders.dispose();
    _medicines.dispose();
    _history.dispose();
    _settings.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          RemindersPage(vm: _reminders, deps: widget.deps),
          MedicinesPage(vm: _medicines, deps: widget.deps),
          HistoryPage(vm: _history),
          SettingsPage(vm: _settings),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.alarm_outlined),
            selectedIcon: Icon(Icons.alarm),
            label: 'Reminders',
          ),
          NavigationDestination(
            icon: Icon(Icons.medication_outlined),
            selectedIcon: Icon(Icons.medication),
            label: 'Medicines',
          ),
          NavigationDestination(
            icon: Icon(Icons.history),
            selectedIcon: Icon(Icons.history),
            label: 'History',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}
