import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../core/time_utils.dart';
import '../../ui/shared/dose_status_line.dart';
import 'reminders_view_model.dart';

/// Alarm-style card: big time, switch, medicine, dose and days, status line.
/// Tapping the card edits it; the switch only enables/disables.
class ReminderCard extends StatelessWidget {
  const ReminderCard({
    super.key,
    required this.data,
    required this.now,
    required this.use24h,
    required this.onToggle,
    required this.onTap,
    required this.onStatusTap,
  });

  final ReminderCardData data;
  final DateTime now;
  final bool use24h;
  final ValueChanged<bool> onToggle;
  final VoidCallback onTap;
  final VoidCallback onStatusTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mint = context.mint;
    final r = data.reminder;
    final rem = r.reminder;
    final enabled = rem.enabled;
    final timeText = formatHourMinute(rem.hour, rem.minute, use24h: use24h);
    final details = [
      if (r.doseText.isNotEmpty) r.doseText,
      describeWeekdays(rem.weekdayMask),
    ].join(' · ');
    final nowMs = toEpochMs(now);

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(kCardRadius),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Space.xl, Space.l, Space.l, Space.m),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Text(
                      timeText,
                      style: theme.textTheme.displayMedium?.copyWith(
                        fontSize: 44,
                        fontWeight: FontWeight.w300,
                        color: enabled ? mint.textPrimary : mint.secondaryReadable,
                      ),
                    ),
                  ),
                  Semantics(
                    label: 'Reminder at $timeText for ${r.medicineName}',
                    child: Switch(value: enabled, onChanged: onToggle),
                  ),
                ],
              ),
              Text(
                r.medicineName,
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: Space.xs),
              Text(
                details,
                style: theme.textTheme.bodyMedium?.copyWith(color: mint.secondaryReadable),
              ),
              const SizedBox(height: Space.s),
              _statusArea(context, nowMs),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statusArea(BuildContext context, int nowMs) {
    final mint = context.mint;
    final style = Theme.of(context).textTheme.bodyLarge?.copyWith(color: mint.secondaryReadable);
    final dose = data.today;
    final rem = data.reminder.reminder;

    if (!rem.enabled) {
      return _plainLine(Icons.notifications_off_outlined, 'Reminder is off', style, mint);
    }
    if (dose != null) {
      return DoseStatusLine(dose: dose, nowMs: nowMs, use24h: use24h, onTap: onStatusTap);
    }
    final next = nextOccurrence(
      now: now,
      hour: rem.hour,
      minute: rem.minute,
      mask: rem.weekdayMask,
    );
    final label = next == null
        ? 'No upcoming reminder'
        : 'Next: ${dayLabel(now, next)} ${formatHourMinute(next.hour, next.minute, use24h: use24h)}';
    return _plainLine(Icons.event_outlined, label, style, mint);
  }

  Widget _plainLine(IconData icon, String text, TextStyle? style, MintColors mint) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 40),
      child: Row(
        children: [
          Icon(icon, size: 22, color: mint.secondaryReadable),
          const SizedBox(width: Space.s),
          Expanded(child: Text(text, style: style)),
        ],
      ),
    );
  }
}
