/// Notification identity rules (blueprint section 9.3).
///
/// Regular reminder: doseId * 2.   Snooze / info: doseId * 2 + 1.
/// Dose ids are AUTOINCREMENT, so an id is never reused and a stale
/// notification can never point at a different dose.
/// Android notification ids are 32-bit, so doseId must stay below
/// 1,073,741,823 (unreachable with a 14-day horizon).

const String kActionSnooze = 'snooze';
const String kActionTaken = 'taken';

int regularNotificationId(int doseId) => doseId * 2;
int snoozeNotificationId(int doseId) => doseId * 2 + 1;

/// Payload format: "d:<doseId>". Anything else is rejected, so an
/// unparseable payload can never mark a dose taken.
String payloadForDose(int doseId) => 'd:$doseId';

int? parseDosePayload(String? payload) {
  if (payload == null) return null;
  final match = RegExp(r'^d:(\d{1,9})$').firstMatch(payload);
  if (match == null) return null;
  final id = int.tryParse(match.group(1)!);
  return (id == null || id <= 0) ? null : id;
}
