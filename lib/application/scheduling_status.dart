import '../core/constants.dart';
import '../core/time_utils.dart';

enum StatusIssue { notificationsDenied, exactUnavailable, horizonShort, scheduleFailed }

/// Everything the "reminders may not arrive" banner and Settings need.
class SchedulingStatus {
  const SchedulingStatus({
    required this.notificationsEnabled,
    required this.exactAllowed,
    required this.horizonThrough,
    required this.failedCount,
    required this.activeReminders,
  });

  final bool notificationsEnabled;
  final bool exactAllowed;
  final DateTime? horizonThrough;
  final int failedCount;
  final int activeReminders;

  int? daysLeft(DateTime now) =>
      horizonThrough == null ? null : daysBetween(now, horizonThrough!);

  List<StatusIssue> issues(DateTime now) {
    final out = <StatusIssue>[];
    if (activeReminders > 0 && !notificationsEnabled) out.add(StatusIssue.notificationsDenied);
    if (activeReminders > 0 && !exactAllowed) out.add(StatusIssue.exactUnavailable);
    final left = daysLeft(now);
    if (activeReminders > 0 && left != null && left < kHorizonWarnDays) {
      out.add(StatusIssue.horizonShort);
    }
    if (failedCount > 0) out.add(StatusIssue.scheduleFailed);
    return out;
  }
}
