import 'dart:ui';

import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../app/bootstrap.dart';
import '../services/notification_gateway.dart';

/// Entry point for Snooze / Taken pressed while the app UI is not running.
///
/// Requirements (plugin README):
///  * top-level function,
///  * @pragma('vm:entry-point') so release-mode tree shaking keeps it,
///  * passed to initialize() as onDidReceiveBackgroundNotificationResponse.
///
/// It runs in a SEPARATE isolate/engine. It therefore builds its own
/// dependencies, never touches UI state, does not call
/// gateway.initialize(), and never closes the database (sqflite
/// multi-isolate rule). Release-mode behaviour with a killed app is
/// test T29 and must be proven on a physical phone.
@pragma('vm:entry-point')
Future<void> medilogNotificationBackgroundHandler(NotificationResponse response) async {
  WidgetsFlutterBinding.ensureInitialized();
  DartPluginRegistrant.ensureInitialized();
  try {
    final deps = AppDependencies.create();
    await deps.actionProcessor.process(
      payload: response.payload,
      actionId: response.actionId,
    );
  } catch (e) {
    // Never log health data: only the exception type.
    logSafe('background action failed', e);
  }
}
