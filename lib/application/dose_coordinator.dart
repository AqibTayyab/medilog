import '../core/clock.dart';
import '../core/constants.dart';
import '../core/time_utils.dart';
import '../data/models/dose_log.dart';
import '../data/repositories/dose_repository.dart';
import '../data/repositories/reminder_repository.dart';
import '../services/notification_gateway.dart';
import 'horizon_service.dart';
import 'notification_texts.dart';

enum DoseActionKind {
  /// The change was made.
  applied,

  /// Nothing to do (already taken/skipped, snooze already outstanding...).
  noop,

  /// Snooze not set because it would reach the next dose of the same medicine.
  suppressed,

  /// The notification action referred to a dose that no longer applies.
  stale,

  /// The dose row does not exist (deleted or reset).
  notFound,

  /// The database changed but the OS scheduler call failed.
  failed,
}

class DoseActionResult {
  const DoseActionResult(this.kind, {this.message, this.snoozedUntilUtc});

  final DoseActionKind kind;
  final String? message;
  final int? snoozedUntilUtc;
}

/// Taken / Snooze / Skip / Undo. Used by BOTH the UI and the notification
/// action isolate (via ActionProcessor), so status rules exist exactly once.
class DoseCoordinator {
  DoseCoordinator({
    required this.doses,
    required this.reminders,
    required this.gateway,
    required this.horizon,
    required this.texts,
    required this.clock,
    required this.use24Hour,
  });

  final DoseRepository doses;
  final ReminderRepository reminders;
  final NotificationGateway gateway;
  final HorizonService horizon;
  final NotificationTexts texts;
  final Clock clock;
  final bool Function() use24Hour;

  /// A notification action is only trusted when the row exists, its reminder is
  /// live and enabled, and the reminder version still matches the row. Anything
  /// else is a harmless no-op that only dismisses the visible notification.
  Future<bool> _isActionable(DoseLog dose) async {
    final reminder = await reminders.getById(dose.reminderId);
    return reminder != null &&
        !reminder.isDeleted &&
        reminder.enabled &&
        reminder.version == dose.reminderVersion;
  }

  Future<void> _cancelBoth(int doseId) async {
    try {
      await gateway.cancelDose(doseId);
    } catch (e) {
      logSafe('cancel failed', e);
    }
  }

  Future<void> _afterChange() async {
    try {
      await horizon.ensureHorizon();
    } catch (e) {
      logSafe('ensureHorizon failed', e);
    }
  }

  // ------------------------------------------------------------------ Taken

  Future<DoseActionResult> takenDose(int doseId, {bool fromNotification = false}) async {
    final dose = await doses.getById(doseId);
    if (dose == null) {
      await _cancelBoth(doseId);
      return const DoseActionResult(DoseActionKind.notFound);
    }
    if (fromNotification && !await _isActionable(dose)) {
      await _cancelBoth(doseId);
      return const DoseActionResult(DoseActionKind.stale);
    }
    final nowMs = toEpochMs(clock.now());
    final changed = await doses.markTaken(doseId, nowMs);
    await _cancelBoth(doseId); // displayed + outstanding snooze
    await _afterChange();
    return changed == 1
        ? const DoseActionResult(DoseActionKind.applied, message: 'Marked as taken')
        : const DoseActionResult(DoseActionKind.noop, message: 'Already recorded');
  }

  // ----------------------------------------------------------------- Snooze

  Future<DoseActionResult> snoozeDose(int doseId, {bool fromNotification = false}) async {
    final dose = await doses.getById(doseId);
    if (dose == null) {
      await _cancelBoth(doseId);
      return const DoseActionResult(DoseActionKind.notFound);
    }
    if (fromNotification && !await _isActionable(dose)) {
      await _cancelBoth(doseId);
      return const DoseActionResult(DoseActionKind.stale);
    }
    if (dose.status != DoseStatus.pending) {
      return const DoseActionResult(DoseActionKind.noop, message: 'Already recorded');
    }

    final nowMs = toEpochMs(clock.now());
    final untilMs = nowMs + const Duration(minutes: kSnoozeMinutes).inMilliseconds;

    // Next-dose boundary (software policy, not medical advice): a snooze must
    // not reach the next regular occurrence of the same medicine. This read-only
    // check runs BEFORE the write, so nothing needs reverting. (Decision D14.)
    final reminder = await reminders.getById(dose.reminderId);
    if (reminder != null) {
      final nextMs = await doses.nextScheduledAfter(
        medicineId: reminder.medicineId,
        afterMs: dose.scheduledAtUtc,
      );
      if (nextMs != null && untilMs >= nextMs) {
        final nextText = formatInstant(nextMs, use24h: use24Hour());
        try {
          await gateway.showInfo(
            doseId: doseId,
            title: 'MediLog',
            body: 'Snooze not set. The next reminder is at $nextText.',
          );
        } catch (e) {
          logSafe('info notification failed', e);
        }
        return DoseActionResult(
          DoseActionKind.suppressed,
          message: 'Snooze not set: the next reminder is at $nextText.',
        );
      }
    }

    // Conditional update: ignores a second tap while a snooze is outstanding.
    final changed = await doses.snooze(id: doseId, untilMs: untilMs, nowMs: nowMs);
    if (changed == 0) {
      return const DoseActionResult(DoseActionKind.noop, message: 'Already snoozed');
    }

    try {
      final text = await texts.forDose(dose);
      await gateway.scheduleSnooze(
        doseId: doseId,
        atUtcMs: untilMs,
        title: text.title,
        body: text.body,
      );
    } catch (e) {
      await doses.revertSnooze(
        id: doseId,
        untilMs: untilMs,
        nowMs: nowMs,
        error: safeError(e),
      );
      return const DoseActionResult(
        DoseActionKind.failed,
        message: 'Snooze could not be scheduled',
      );
    }

    // SQLite and the scheduler share no transaction: re-read after scheduling.
    // If Taken raced in, remove the snooze we just registered.
    final after = await doses.getById(doseId);
    if (after == null || after.status != DoseStatus.pending) {
      try {
        await gateway.cancelSnooze(doseId);
      } catch (e) {
        logSafe('cancel snooze failed', e);
      }
    }

    await _afterChange();
    return DoseActionResult(
      DoseActionKind.applied,
      message: 'Snoozed for $kSnoozeMinutes minutes',
      snoozedUntilUtc: untilMs,
    );
  }

  // ------------------------------------------------------------- Skip / Undo

  Future<DoseActionResult> skipDose(int doseId) async {
    final nowMs = toEpochMs(clock.now());
    final changed = await doses.skip(doseId, nowMs);
    await _cancelBoth(doseId);
    await _afterChange();
    return changed == 1
        ? const DoseActionResult(DoseActionKind.applied, message: 'Marked as skipped')
        : const DoseActionResult(DoseActionKind.noop, message: 'Already recorded');
  }

  /// Correction. Does not send a new alert by itself.
  Future<DoseActionResult> undoDose(int doseId) async {
    final nowMs = toEpochMs(clock.now());
    final changed = await doses.undo(doseId, nowMs);
    await _afterChange();
    return changed == 1
        ? const DoseActionResult(DoseActionKind.applied, message: 'Status cleared')
        : const DoseActionResult(DoseActionKind.noop, message: 'Nothing to undo');
  }
}
