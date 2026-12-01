/// Pure date/time helpers. No Flutter imports, so they are easy to test.
///
/// Conventions:
///  * Stored instants are UTC epoch milliseconds.
///  * A dose also stores its original local date as 'YYYY-MM-DD'.
///  * Weekday mask: Monday = 1, Tuesday = 2, Wednesday = 4, ... Sunday = 64.
///    In Dart: bit = 1 << (DateTime.weekday - 1).

const int kAllWeekdaysMask = 127;
const List<String> kWeekdayShort = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

int weekdayBit(int dartWeekday) => 1 << (dartWeekday - 1);

bool maskIncludes(int mask, int dartWeekday) =>
    (mask & weekdayBit(dartWeekday)) != 0;

int maskFromWeekdays(Iterable<int> weekdays) =>
    weekdays.fold<int>(0, (acc, d) => acc | weekdayBit(d));

List<int> weekdaysFromMask(int mask) =>
    [for (var d = 1; d <= 7; d++) if (maskIncludes(mask, d)) d];

String describeWeekdays(int mask) {
  if (mask == kAllWeekdaysMask) return 'Every day';
  return weekdaysFromMask(mask).map((d) => kWeekdayShort[d - 1]).join(', ');
}

String _two(int n) => n.toString().padLeft(2, '0');

String localDateKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${_two(d.month)}-${_two(d.day)}';

DateTime parseLocalDateKey(String key) {
  final p = key.split('-');
  return DateTime(int.parse(p[0]), int.parse(p[1]), int.parse(p[2]));
}

DateTime localDay(DateTime d) => DateTime(d.year, d.month, d.day);

/// Calendar-day addition that is safe across daylight-saving changes.
DateTime addDays(DateTime day, int n) => DateTime(day.year, day.month, day.day + n);

/// Whole calendar days from [a] to [b], ignoring time of day and DST.
int daysBetween(DateTime a, DateTime b) =>
    DateTime.utc(b.year, b.month, b.day)
        .difference(DateTime.utc(a.year, a.month, a.day))
        .inDays;

DateTime localInstant(DateTime day, int hour, int minute) =>
    DateTime(day.year, day.month, day.day, hour, minute);

int toEpochMs(DateTime dt) => dt.toUtc().millisecondsSinceEpoch;

/// Returns a local DateTime for stored epoch milliseconds.
DateTime fromEpochMs(int ms) => DateTime.fromMillisecondsSinceEpoch(ms);

String formatHourMinute(int hour, int minute, {required bool use24h}) {
  if (use24h) return '${_two(hour)}:${_two(minute)}';
  final h12 = hour % 12 == 0 ? 12 : hour % 12;
  final suffix = hour < 12 ? 'AM' : 'PM';
  return '$h12:${_two(minute)} $suffix';
}

String formatInstant(int epochMs, {required bool use24h}) {
  final t = fromEpochMs(epochMs);
  return formatHourMinute(t.hour, t.minute, use24h: use24h);
}

const List<String> _monthShort = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

String formatDateLong(DateTime d) =>
    '${kWeekdayShort[d.weekday - 1]}, ${d.day} ${_monthShort[d.month - 1]} ${d.year}';

String dayLabel(DateTime now, DateTime target) {
  final diff = daysBetween(now, target);
  if (diff == 0) return 'Today';
  if (diff == 1) return 'Tomorrow';
  if (diff == -1) return 'Yesterday';
  return kWeekdayShort[target.weekday - 1];
}

/// One planned occurrence of a reminder.
class PlannedDose {
  const PlannedDose({required this.day, required this.at});

  final DateTime day; // local midnight of the occurrence's date
  final DateTime at; // local instant of the occurrence

  String get dateKey => localDateKey(day);
  int get atUtcMs => toEpochMs(at);
}

/// Occurrences of one reminder for today .. today+[days]-1 that are still in
/// the future. Weekday patterns are plain date generation.
List<PlannedDose> planDoses({
  required DateTime now,
  required int hour,
  required int minute,
  required int weekdayMask,
  int days = 14,
  Duration lead = const Duration(seconds: 2),
}) {
  final today = localDay(now);
  final earliest = now.add(lead);
  final out = <PlannedDose>[];
  for (var i = 0; i < days; i++) {
    final day = addDays(today, i);
    if (!maskIncludes(weekdayMask, day.weekday)) continue;
    final at = localInstant(day, hour, minute);
    if (!at.isAfter(earliest)) continue;
    out.add(PlannedDose(day: day, at: at));
  }
  return out;
}

/// The next occurrence after [now], or null if the mask is empty.
DateTime? nextOccurrence({
  required DateTime now,
  required int hour,
  required int minute,
  required int mask,
}) {
  if (mask == 0) return null;
  final today = localDay(now);
  for (var i = 0; i < 8; i++) {
    final day = addDays(today, i);
    if (!maskIncludes(mask, day.weekday)) continue;
    final at = localInstant(day, hour, minute);
    if (at.isAfter(now)) return at;
  }
  return null;
}
