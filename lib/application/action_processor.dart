import '../core/notification_ids.dart';
import 'dose_coordinator.dart';

/// Turns a notification response (payload + action id) into a DoseCoordinator
/// call. The main isolate and the background callback both use this class, and
/// it never touches UI state.
class ActionProcessor {
  ActionProcessor({required this.doseCoordinator});

  final DoseCoordinator doseCoordinator;

  /// Returns null when the response is not an action we handle (for example,
  /// a plain tap on the notification body, or an unparseable payload).
  Future<DoseActionResult?> process({
    required String? payload,
    required String? actionId,
  }) async {
    final doseId = parseDosePayload(payload);
    if (doseId == null) return null; // never guess an occurrence
    switch (actionId) {
      case kActionTaken:
        return doseCoordinator.takenDose(doseId, fromNotification: true);
      case kActionSnooze:
        return doseCoordinator.snoozeDose(doseId, fromNotification: true);
      default:
        return null;
    }
  }
}
