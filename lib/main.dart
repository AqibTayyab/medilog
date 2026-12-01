import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'app/app.dart';
import 'app/bootstrap.dart';
import 'platform/background_callback.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final deps = AppDependencies.create();

  // Foreground callback: only used if an action is configured to open the UI.
  // Our action buttons use showsUserInterface: false, so Snooze and Taken are
  // normally delivered to the background callback below. Both paths run the
  // same ActionProcessor.
  await deps.gateway.initialize(
    onResponse: (NotificationResponse response) async {
      await deps.actionProcessor.process(
        payload: response.payload,
        actionId: response.actionId,
      );
      deps.refresh.bump();
    },
    onBackgroundResponse: medilogNotificationBackgroundHandler,
  );

  runApp(MediLogApp(deps: deps));
}
