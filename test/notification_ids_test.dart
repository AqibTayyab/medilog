import 'package:flutter_test/flutter_test.dart';
import 'package:medilog/core/notification_ids.dart';

// Written but NOT RUN yet (see docs/TEST_RESULTS.md).
void main() {
  test('regular and snooze ids never collide between doses', () {
    expect(regularNotificationId(5), 10);
    expect(snoozeNotificationId(5), 11);
    final seen = <int>{};
    for (var id = 1; id <= 1000; id++) {
      expect(seen.add(regularNotificationId(id)), isTrue);
      expect(seen.add(snoozeNotificationId(id)), isTrue);
    }
  });

  test('payload round trip', () {
    expect(parseDosePayload(payloadForDose(42)), 42);
  });

  test('malformed payloads are rejected, never guessed', () {
    for (final bad in [null, '', 'd:', 'd:0', 'd:-1', 'x:1', 'd:1 ', ' d:1', 'd:abc', 'd:1234567890']) {
      expect(parseDosePayload(bad), isNull, reason: 'payload: $bad');
    }
  });
}
