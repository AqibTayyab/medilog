import '../core/clock.dart';
import '../core/constants.dart';
import '../core/notification_ids.dart';
import '../core/time_utils.dart';
import '../data/models/dose_log.dart';
import '../data/repositories/dose_repository.dart';
import '../data/repositories/meta_repository.dart';
import '../data/repositories/reminder_repository.dart';
import '../services/notification_gateway.dart';
import 'notification_texts.dart';

class HorizonReport {
  const HorizonReport({
    this.created = 0,
    this.scheduled = 0,
    this.failed = 0,
    this.firstError,
  });

  final int created;
  final int scheduled;
  final int failed;
  final String? firstError;
}

/// Keeps dated one-shot notifications topped up for today .. today+13 and
/// reconciles the database with the OS scheduler.
///
/// Idempotent and serialized (one run at a time per isolate). It never uses
/// transactions, so it is also safe to call from the notification-action
/// isolate. Runs on launch, resume, after every notification action, and after
/// any edit/toggle/archive/delete.
class HorizonService {
  HorizonService({
    required this.doses,
    required this.reminders,
    required this.meta,
    required this.gateway,
    required this.texts,
    required this.clock,
  });

  final DoseRepository doses;
  final ReminderRepository reminders;
  final MetaRepository meta;
  final NotificationGateway gateway;
  final NotificationTexts texts;
  final Clock clock;

  Future<void> _tail = Future<void>.value();

  Future<HorizonReport> ensureHorizon() {
    final result = _tail.then((_) => _run());
    _tail = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  Future<HorizonReport> _run() async {
    final now = clock.now();
    final nowMs = toEpochMs(now);
    var created = 0;
    var scheduled = 0;
    var failed = 0;
    String? firstError;

    // A. Exact <-> inexact changed: everything must be re-registered.
    final mode = await gateway.currentMode();
    if (await meta.get(MetaKeys.scheduleMode) != mode.name) {
      await doses.markFutureUnscheduled(nowMs);
      await meta.set(MetaKeys.scheduleMode, mode.name);
    }

    // B. Cancel + delete future doses of reminders that no longer apply
    //    (disabled, deleted, edited, medicine archived).
    final obsolete = await doses.futureIdsOfInactiveReminders(nowMs);
    for (final id in obsolete) {
      await _safeCancel(id);
    }
    await doses.deleteByIds(obsolete);

    // C. Outstanding snoozes of inactive reminders are cancelled too.
    for (final id in await doses.snoozedIdsOfInactiveReminders(nowMs)) {
      await _safeCancelSnooze(id);
      await doses.clearSnooze(id, nowMs);
    }

    // D. Create missing dose rows and repair instants (timezone / clock change).
    final active = await reminders.listActiveForScheduling();
    final todayKey = localDateKey(localDay(now));
    for (final r in active) {
      final rem = r.reminder;
      final existing = {
        for (final d in await doses.rowsFromDate(
          reminderId: rem.id,
          reminderVersion: rem.version,
          fromLocalDate: todayKey,
        ))
          d.localDate: d,
      };
      final plan = planDoses(
        now: now,
        hour: rem.hour,
        minute: rem.minute,
        weekdayMask: rem.weekdayMask,
        days: kHorizonDays,
        lead: kScheduleLead,
      );
      for (final p in plan) {
        final row = existing[p.dateKey];
        if (row == null) {
          await doses.insertIgnore(
            reminderId: rem.id,
            reminderVersion: rem.version,
            localDate: p.dateKey,
            scheduledAtUtc: p.atUtcMs,
            nameSnapshot: r.medicineName,
            doseSnapshot: r.doseText,
            nowMs: nowMs,
          );
          created++;
        } else if (row.status == DoseStatus.pending &&
            row.scheduledAtUtc > nowMs &&
            row.scheduledAtUtc != p.atUtcMs) {
          await doses.reschedule(id: row.id, scheduledAtUtc: p.atUtcMs, nowMs: nowMs);
        }
      }
    }

    // E. Reconcile with the OS: anything we think is scheduled but the OS does
    //    not list is marked unscheduled so step F registers it again.
    Set<int>? osPending;
    try {
      osPending = await gateway.pendingIds();
    } catch (e) {
      logSafe('pendingIds failed', e);
    }
    if (osPending != null) {
      for (final d in await doses.futureMarkedScheduled(nowMs)) {
        if (!osPending.contains(regularNotificationId(d.id))) {
          await doses.setReminderState(
            id: d.id,
            state: ReminderState.unscheduled,
            nowMs: nowMs,
          );
        }
      }
      for (final d in await doses.activeSnoozes(nowMs)) {
        if (!osPending.contains(snoozeNotificationId(d.id))) {
          try {
            final text = await texts.forDose(d);
            await gateway.scheduleSnooze(
              doseId: d.id,
              atUtcMs: d.snoozedUntilUtc!,
              title: text.title,
              body: text.body,
            );
          } catch (e) {
            logSafe('snooze restore failed', e);
          }
        }
      }
    }

    // F. Register every future pending dose the OS does not have yet.
    for (final d in await doses.futureNeedingSchedule(nowMs)) {
      try {
        final text = await texts.forDose(d);
        await gateway.scheduleDose(
          doseId: d.id,
          atUtcMs: d.scheduledAtUtc,
          title: text.title,
          body: text.body,
        );
        await doses.setReminderState(id: d.id, state: ReminderState.scheduled, nowMs: nowMs);
        scheduled++;
      } catch (e) {
        failed++;
        firstError ??= safeError(e);
        await doses.setReminderState(
          id: d.id,
          state: ReminderState.failed,
          error: safeError(e),
          nowMs: nowMs,
        );
      }
    }

    // G. Remember how far the horizon reaches ("Reminders scheduled through").
    await meta.set(
      MetaKeys.horizonThrough,
      active.isEmpty ? '' : localDateKey(addDays(localDay(now), kHorizonDays - 1)),
    );

    return HorizonReport(
      created: created,
      scheduled: scheduled,
      failed: failed,
      firstError: firstError,
    );
  }

  Future<void> _safeCancel(int doseId) async {
    try {
      await gateway.cancelDose(doseId);
    } catch (e) {
      logSafe('cancel failed', e);
    }
  }

  Future<void> _safeCancelSnooze(int doseId) async {
    try {
      await gateway.cancelSnooze(doseId);
    } catch (e) {
      logSafe('cancel snooze failed', e);
    }
  }
}
