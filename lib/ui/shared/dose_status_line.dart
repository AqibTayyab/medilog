import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../core/time_utils.dart';
import '../../data/models/dose_log.dart';

/// Icon + text for a dose's display state. Status is never colour alone.
class DoseStatusInfo {
  const DoseStatusInfo({required this.icon, required this.text, required this.color});

  final IconData icon;
  final String text;
  final Color color;

  static DoseStatusInfo of(BuildContext context, DoseLog dose, int nowMs, {required bool use24h}) {
    final mint = context.mint;
    switch (displayStateOf(dose, nowMs)) {
      case DoseDisplay.upcoming:
        return DoseStatusInfo(icon: Icons.schedule, text: 'Upcoming', color: mint.secondaryReadable);
      case DoseDisplay.pending:
        return DoseStatusInfo(icon: Icons.notifications_active_outlined, text: 'Pending', color: mint.accentStrong);
      case DoseDisplay.snoozed:
        return DoseStatusInfo(
          icon: Icons.snooze,
          text: 'Snoozed until ${formatInstant(dose.snoozedUntilUtc!, use24h: use24h)}',
          color: mint.accentStrong,
        );
      case DoseDisplay.taken:
        return DoseStatusInfo(
          icon: Icons.check_circle_outline,
          text: 'Taken ${formatInstant(dose.takenAtUtc ?? dose.updatedAtUtc, use24h: use24h)}',
          color: mint.accentStrong,
        );
      case DoseDisplay.skipped:
        return DoseStatusInfo(icon: Icons.skip_next_outlined, text: 'Skipped', color: mint.secondaryReadable);
      case DoseDisplay.overdue:
        return DoseStatusInfo(icon: Icons.warning_amber_rounded, text: 'Overdue, unconfirmed', color: mint.warning);
    }
  }
}

/// Tappable status line on a reminder card ("Today: Taken 08:03").
class DoseStatusLine extends StatelessWidget {
  const DoseStatusLine({
    super.key,
    required this.dose,
    required this.nowMs,
    required this.use24h,
    required this.onTap,
  });

  final DoseLog dose;
  final int nowMs;
  final bool use24h;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final info = DoseStatusInfo.of(context, dose, nowMs, use24h: use24h);
    final label = 'Today: ${info.text}';
    return Semantics(
      button: true,
      label: '$label. Double tap to change.',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(
            children: [
              Icon(info.icon, size: 22, color: info.color),
              const SizedBox(width: Space.s),
              Expanded(
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: info.color,
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ),
              Icon(Icons.chevron_right, color: context.mint.secondaryReadable),
            ],
          ),
        ),
      ),
    );
  }
}
