import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../core/constants.dart';
import '../../core/time_utils.dart';
import '../../ui/shared/medilog_logo.dart';
import 'settings_view_model.dart';

/// Settings tab: permission and timing status, privacy, reset, and About.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key, required this.vm});

  final SettingsViewModel vm;

  Future<void> _confirmReset(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: Icon(Icons.warning_amber_rounded, color: ctx.mint.danger),
        title: const Text('Reset all data?'),
        content: const Text(
          'This cancels every reminder and permanently deletes all medicines, '
          'reminders and dose history on this phone. It cannot be undone.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: ctx.mint.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Reset everything'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await vm.resetAll();
    if (context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('All data was reset')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: vm,
      builder: (context, _) {
        final theme = Theme.of(context);
        final mint = context.mint;
        final status = vm.status;

        return Scaffold(
          appBar: AppBar(title: const MediLogTitle(subtitle: 'Settings')),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(Space.l, Space.s, Space.l, Space.xxl),
            children: [
              if (vm.error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: Space.m),
                  child: Text(vm.error!, style: TextStyle(color: mint.danger)),
                ),
              _section(context, 'Reminders and permissions', [
                _statusTile(
                  context,
                  icon: status?.notificationsEnabled == true
                      ? Icons.notifications_active_outlined
                      : Icons.notifications_off_outlined,
                  title: 'Notifications',
                  value: status == null
                      ? 'Checking…'
                      : (status.notificationsEnabled ? 'Allowed' : 'Not allowed'),
                  action: status?.notificationsEnabled == false
                      ? TextButton(onPressed: vm.requestNotifications, child: const Text('Allow'))
                      : null,
                  footnote: status?.notificationsEnabled == false
                      ? 'If no prompt appears, open Android Settings, Apps, MediLog, Notifications.'
                      : null,
                ),
                const Divider(height: 1),
                _statusTile(
                  context,
                  icon: Icons.timer_outlined,
                  title: 'Exact timing',
                  value: status == null
                      ? 'Checking…'
                      : (status.exactAllowed ? 'On' : 'Off: reminders may arrive a few minutes late'),
                  action: status?.exactAllowed == false
                      ? TextButton(onPressed: vm.openExactSettings, child: const Text('Settings'))
                      : null,
                ),
                const Divider(height: 1),
                _statusTile(
                  context,
                  icon: Icons.event_available_outlined,
                  title: 'Reminders scheduled through',
                  value: status == null
                      ? 'Checking…'
                      : (status.horizonThrough == null
                          ? 'No active reminders'
                          : formatDateLong(status.horizonThrough!)),
                  action: TextButton(
                    onPressed: vm.busy ? null : vm.rescheduleNow,
                    child: const Text('Reschedule'),
                  ),
                  footnote: 'MediLog schedules $kHorizonDays days ahead and tops this up whenever '
                      'you open it or answer a reminder. If you do neither for $kHorizonDays '
                      'days, reminders stop.',
                ),
                if (status != null && status.failedCount > 0) ...[
                  const Divider(height: 1),
                  _statusTile(
                    context,
                    icon: Icons.error_outline,
                    title: 'Scheduling problems',
                    value: '${status.failedCount} upcoming reminder(s) could not be scheduled',
                    action: TextButton(onPressed: vm.rescheduleNow, child: const Text('Retry')),
                  ),
                ],
              ]),
              const SizedBox(height: Space.l),
              _section(context, 'Privacy', [
                SwitchListTile(
                  title: const Text('Show medicine name in notifications'),
                  subtitle: const Text(
                    'Off by default. When off, the lock screen shows generic text only.',
                  ),
                  value: vm.showNames,
                  onChanged: vm.busy ? null : vm.setShowNames,
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(Space.l, 0, Space.l, Space.l),
                  child: Text(
                    kStorageNotice,
                    style: theme.textTheme.bodySmall?.copyWith(color: mint.secondaryReadable),
                  ),
                ),
              ]),
              const SizedBox(height: Space.l),
              _section(context, 'Data', [
                Padding(
                  padding: const EdgeInsets.all(Space.l),
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: mint.danger,
                      side: BorderSide(color: mint.danger),
                    ),
                    onPressed: vm.busy ? null : () => _confirmReset(context),
                    icon: const Icon(Icons.delete_forever_outlined),
                    label: const Text('Reset all data'),
                  ),
                ),
              ]),
              const SizedBox(height: Space.l),
              _about(context),
            ],
          ),
        );
      },
    );
  }

  Widget _section(BuildContext context, String title, List<Widget> children) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(Space.s, 0, 0, Space.s),
          child: Semantics(
            header: true,
            child: Text(
              title,
              style: theme.textTheme.titleSmall?.copyWith(
                color: context.mint.secondaryReadable,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        Card(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(kCardRadius),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
          ),
        ),
      ],
    );
  }

  Widget _statusTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String value,
    Widget? action,
    String? footnote,
  }) {
    final theme = Theme.of(context);
    final mint = context.mint;
    return Padding(
      padding: const EdgeInsets.fromLTRB(Space.l, Space.m, Space.s, Space.m),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(icon, color: mint.accentStrong),
          ),
          const SizedBox(width: Space.m),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                Text(value, style: theme.textTheme.bodyMedium),
                if (footnote != null)
                  Padding(
                    padding: const EdgeInsets.only(top: Space.xs),
                    child: Text(
                      footnote,
                      style: theme.textTheme.bodySmall?.copyWith(color: mint.secondaryReadable),
                    ),
                  ),
              ],
            ),
          ),
          if (action != null) action,
        ],
      ),
    );
  }

  Widget _about(BuildContext context) {
    final theme = Theme.of(context);
    final mint = context.mint;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Space.xl),
        child: Column(
          children: [
            const MediLogMark(size: 72),
            const SizedBox(height: Space.m),
            Text(kAppName, style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: Space.xs),
            Text(
              kAuthorLine,
              style: theme.textTheme.titleSmall?.copyWith(
                color: mint.accentStrong,
                fontWeight: FontWeight.w700,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: Space.xs),
            Text(
              kVersionLabel,
              style: theme.textTheme.bodySmall?.copyWith(color: mint.secondaryReadable),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: Space.l),
            Text(kSafetyNotice, style: theme.textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}
