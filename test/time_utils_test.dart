import 'package:flutter_test/flutter_test.dart';
import 'package:medilog/core/time_utils.dart';

// Written but NOT RUN yet (see docs/TEST_RESULTS.md).
// Reference date: Friday 16 October 2026.
void main() {
  group('weekday masks', () {
    test('Monday is bit 1 and Sunday is bit 64', () {
      expect(weekdayBit(DateTime.monday), 1);
      expect(weekdayBit(DateTime.sunday), 64);
    });

    test('Mon/Wed/Fri = 21 and round-trips', () {
      final mask = maskFromWeekdays([DateTime.monday, DateTime.wednesday, DateTime.friday]);
      expect(mask, 21);
      expect(weekdaysFromMask(mask), [1, 3, 5]);
    });

    test('description', () {
      expect(describeWeekdays(kAllWeekdaysMask), 'Every day');
      expect(describeWeekdays(21), 'Mon, Wed, Fri');
    });
  });

  group('formatting', () {
    test('date key is zero padded', () {
      expect(localDateKey(DateTime(2026, 10, 6)), '2026-10-06');
      expect(parseLocalDateKey('2026-10-06'), DateTime(2026, 10, 6));
    });

    test('12 and 24 hour', () {
      expect(formatHourMinute(0, 5, use24h: false), '12:05 AM');
      expect(formatHourMinute(13, 0, use24h: false), '1:00 PM');
      expect(formatHourMinute(8, 3, use24h: true), '08:03');
    });

    test('daysBetween ignores time of day', () {
      expect(daysBetween(DateTime(2026, 3, 28, 23, 59), DateTime(2026, 3, 30, 0, 1)), 2);
    });
  });

  group('planDoses (horizon generation)', () {
    test('every day, time already passed today -> 13 future days, none today', () {
      final plan = planDoses(
        now: DateTime(2026, 10, 16, 9, 0),
        hour: 8,
        minute: 0,
        weekdayMask: kAllWeekdaysMask,
      );
      expect(plan.length, 13);
      expect(plan.first.dateKey, '2026-10-17');
      expect(plan.last.dateKey, '2026-10-29');
    });

    test('every day, time still ahead today -> 14 days starting today', () {
      final plan = planDoses(
        now: DateTime(2026, 10, 16, 7, 0),
        hour: 8,
        minute: 0,
        weekdayMask: kAllWeekdaysMask,
      );
      expect(plan.length, 14);
      expect(plan.first.dateKey, '2026-10-16');
    });

    test('Mon/Wed/Fri 20:00 only produces those weekdays', () {
      final plan = planDoses(
        now: DateTime(2026, 10, 16, 9, 0),
        hour: 20,
        minute: 0,
        weekdayMask: 21,
      );
      expect(
        plan.map((p) => p.dateKey).toList(),
        ['2026-10-16', '2026-10-19', '2026-10-21', '2026-10-23', '2026-10-26', '2026-10-28'],
      );
    });

    test('an occurrence inside the lead window is skipped', () {
      final plan = planDoses(
        now: DateTime(2026, 10, 16, 7, 59, 59),
        hour: 8,
        minute: 0,
        weekdayMask: kAllWeekdaysMask,
      );
      expect(plan.first.dateKey, '2026-10-17');
    });
  });

  group('nextOccurrence', () {
    test('Friday-only reminder after its time passed -> next Friday', () {
      final next = nextOccurrence(
        now: DateTime(2026, 10, 16, 9, 0),
        hour: 8,
        minute: 0,
        mask: weekdayBit(DateTime.friday),
      );
      expect(next, DateTime(2026, 10, 23, 8, 0));
    });

    test('empty mask has no next occurrence', () {
      expect(nextOccurrence(now: DateTime(2026, 10, 16), hour: 8, minute: 0, mask: 0), isNull);
    });
  });
}
