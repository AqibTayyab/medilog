import 'package:flutter/material.dart';

import '../../app/bootstrap.dart';
import '../../app/theme.dart';
import '../../application/reminder_coordinator.dart';
import '../../application/scheduling_status.dart';
import '../../core/time_utils.dart';
import '../../ui/shared/dose_action_sheet.dart';
import '../../ui/shared/empty_state.dart';
import '../../ui/shared/medilog_logo.dart';
import '../../ui/shared/scheduling_banner.dart';
import 'reminder_card.dart';
import 'reminder_editor_page.dart';
import 'reminders_view_model.dart';

/// Home tab: the alarm-style reminder list.
class RemindersPage extends StatelessWidget {
  const RemindersPage({super.key, required this.vm, required this.deps});

  final RemindersViewModel vm;
  final AppDependencies deps;

  void _snack(BuildContext context, String message, {SnackBarAction? action}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          action: action,
          // Since Flutter 3.38 a SnackBar with an action stays until dismissed;
          // persist: false restores auto-dismiss.
          persist: false,
        ),
      );
  }

  void _reportSave(BuildContext context, SaveOutcome? outcome) {
    if (outcome == null || outcome.scheduled) return;
    _snack(
      context,
      'Saved, but reminders could not be scheduled'
      '${outcome.error == null ? '' : ' (${outcome.error})'}',
      action: SnackBarAction(label: 'Retry', onPressed: vm.rescheduleNow),
    );
  }

  Future<void> _openEditor(BuildContext context, {ReminderCardData? item}) async {
    final outcome = await Navigator.of(context).push<SaveOutcome>(
      MaterialPageRoute(
        builder: (_) => ReminderEditorPage(deps: deps, editing: item?.reminder),
      ),
    );
    await vm.load();
    if (context.mounted) _reportSave(context, outcome);
  }

  Future<void> _openStatusSheet(BuildContext context, ReminderCardData item) async {
    final dose = item.today;
    if (dose == null) return;
    final use24h = AppDependencies.deviceUses24Hour();
    final action = await showDoseActionSheet(
      context,
      dose: dose,
      title: item.reminder.medicineName,
      subtitle: formatInstant(dose.scheduledAtUtc, use24h: use24h),
      nowMs: toEpochMs(deps.clock.now()),
      use24h: use24h,
    );
    if (action == null) return;
    final result = switch (action) {
      DoseSheetAction.taken => await vm.taken(dose.id),
      DoseSheetAction.skip => await vm.skip(dose.id),
      DoseSheetAction.undo => await vm.undo(dose.id),
    };
    if (context.mounted && result.message != null) _snack(context, result.message!);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: vm,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(title: const MediLogTitle(subtitle: 'Reminders')),
          floatingActionButton: FloatingActionButton.extended(
            heroTag: null,
            onPressed: () => _openEditor(context),
            icon: const Icon(Icons.add),
            label: const Text('Add reminder'),
          ),
          body: _body(context),
        );
      },
    );
  }

  Widget _body(BuildContext context) {
    if (vm.loading) return const Center(child: CircularProgressIndicator());
    if (vm.error != null) return ErrorState(message: vm.error!, onRetry: vm.load);

    final now = deps.clock.now();
    final use24h = MediaQuery.alwaysUse24HourFormatOf(context);
    final issues = vm.status?.issues(now) ?? const <StatusIssue>[];

    if (vm.items.isEmpty) {
      return Column(
        children: [
          if (issues.isNotEmpty)
            Padding(
              padding: const EdgeInsets.all(Space.l),
              child: _banner(issues),
            ),
          Expanded(
            child: EmptyState(
              icon: Icons.alarm_add_outlined,
              title: 'No medicine reminders yet',
              message: 'Add a reminder to get a notification with Snooze and Taken buttons.',
              actionLabel: 'Add reminder',
              onAction: () => _openEditor(context),
            ),
          ),
        ],
      );
    }

    return RefreshIndicator(
      onRefresh: vm.rescheduleNow,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(Space.l, Space.s, Space.l, 96),
        itemCount: vm.items.length + 1,
        separatorBuilder: (_, __) => const SizedBox(height: Space.m),
        itemBuilder: (context, index) {
          if (index == 0) return _banner(issues);
          final item = vm.items[index - 1];
          return ReminderCard(
            data: item,
            now: now,
            use24h: use24h,
            onTap: () => _openEditor(context, item: item),
            onStatusTap: () => _openStatusSheet(context, item),
            onToggle: (value) async {
              final outcome = await vm.setEnabled(item, value);
              if (context.mounted) _reportSave(context, outcome);
            },
          );
        },
      ),
    );
  }

  Widget _banner(List<StatusIssue> issues) {
    return SchedulingBanner(
      issues: issues,
      onAllowNotifications: vm.requestNotificationPermission,
      onExactSettings: vm.openExactSettings,
      onRescheduleNow: vm.rescheduleNow,
    );
  }
}
