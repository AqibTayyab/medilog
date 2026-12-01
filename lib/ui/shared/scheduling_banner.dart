import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../application/scheduling_status.dart';

/// Visible when scheduling is impaired (blueprint section 5). Failures are
/// distinct from "enabled": a switch that is ON does not promise delivery.
class SchedulingBanner extends StatelessWidget {
  const SchedulingBanner({
    super.key,
    required this.issues,
    required this.onAllowNotifications,
    required this.onExactSettings,
    required this.onRescheduleNow,
  });

  final List<StatusIssue> issues;
  final VoidCallback onAllowNotifications;
  final VoidCallback onExactSettings;
  final VoidCallback onRescheduleNow;

  @override
  Widget build(BuildContext context) {
    if (issues.isEmpty) return const SizedBox.shrink();
    final mint = context.mint;
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: Space.l),
      padding: const EdgeInsets.all(Space.l),
      decoration: BoxDecoration(
        color: mint.cardSurface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: mint.warning, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: mint.warning),
              const SizedBox(width: Space.s),
              Text('Reminders may not arrive on time',
                  style: theme.textTheme.titleMedium?.copyWith(color: mint.warning, fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: Space.s),
          for (final issue in issues) ...[
            Text(_message(issue), style: theme.textTheme.bodyMedium),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(onPressed: _action(issue), child: Text(_actionLabel(issue))),
            ),
          ],
        ],
      ),
    );
  }

  String _message(StatusIssue i) {
    switch (i) {
      case StatusIssue.notificationsDenied:
        return 'Notifications are not allowed, so reminders cannot appear.';
      case StatusIssue.exactUnavailable:
        return 'Exact timing is off. Reminders may arrive a few minutes late.';
      case StatusIssue.horizonShort:
        return 'Reminders are only scheduled for the next few days. Open MediLog '
            'regularly, or tap reschedule, to extend them.';
      case StatusIssue.scheduleFailed:
        return 'Some reminders could not be scheduled with Android.';
    }
  }

  String _actionLabel(StatusIssue i) {
    switch (i) {
      case StatusIssue.notificationsDenied:
        return 'Allow notifications';
      case StatusIssue.exactUnavailable:
        return 'Open exact-timing settings';
      case StatusIssue.horizonShort:
      case StatusIssue.scheduleFailed:
        return 'Reschedule now';
    }
  }

  VoidCallback _action(StatusIssue i) {
    switch (i) {
      case StatusIssue.notificationsDenied:
        return onAllowNotifications;
      case StatusIssue.exactUnavailable:
        return onExactSettings;
      case StatusIssue.horizonShort:
      case StatusIssue.scheduleFailed:
        return onRescheduleNow;
    }
  }
}
