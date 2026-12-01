import 'package:flutter_test/flutter_test.dart';
import 'package:medilog/data/models/dose_log.dart';

// Written but NOT RUN yet (see docs/TEST_RESULTS.md).
void main() {
  final now = DateTime(2026, 10, 16, 20, 0).millisecondsSinceEpoch;
  const minute = 60 * 1000;

  DoseLog dose({
    required int scheduledOffsetMin,
    DoseStatus status = DoseStatus.pending,
    int? snoozedUntilOffsetMin,
  }) {
    return DoseLog(
      id: 1,
      reminderId: 1,
      reminderVersion: 1,
      localDate: '2026-10-16',
      scheduledAtUtc: now + scheduledOffsetMin * minute,
      nameSnapshot: 'Demo Medicine A',
      doseSnapshot: '',
      status: status,
      takenAtUtc: status == DoseStatus.taken ? now : null,
      snoozedUntilUtc:
          snoozedUntilOffsetMin == null ? null : now + snoozedUntilOffsetMin * minute,
      snoozeCount: snoozedUntilOffsetMin == null ? 0 : 1,
      reminderState: ReminderState.scheduled,
      lastError: null,
      updatedAtUtc: now,
    );
  }

  test('future pending dose is upcoming', () {
    expect(displayStateOf(dose(scheduledOffsetMin: 60), now), DoseDisplay.upcoming);
  });

  test('recently due pending dose is pending', () {
    expect(displayStateOf(dose(scheduledOffsetMin: -5), now), DoseDisplay.pending);
  });

  test('pending for more than 30 minutes is overdue (display only)', () {
    expect(displayStateOf(dose(scheduledOffsetMin: -31), now), DoseDisplay.overdue);
  });

  test('outstanding snooze shows snoozed, even if long overdue', () {
    expect(
      displayStateOf(dose(scheduledOffsetMin: -120, snoozedUntilOffsetMin: 5), now),
      DoseDisplay.snoozed,
    );
  });

  test('an elapsed snooze no longer shows snoozed', () {
    expect(
      displayStateOf(dose(scheduledOffsetMin: -5, snoozedUntilOffsetMin: -1), now),
      DoseDisplay.pending,
    );
  });

  test('taken and skipped', () {
    expect(displayStateOf(dose(scheduledOffsetMin: -5, status: DoseStatus.taken), now), DoseDisplay.taken);
    expect(displayStateOf(dose(scheduledOffsetMin: -5, status: DoseStatus.skipped), now), DoseDisplay.skipped);
  });
}
