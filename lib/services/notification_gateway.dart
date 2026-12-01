import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_10y.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../core/notification_ids.dart';

enum ScheduleMode { exact, inexact }

/// Everything the app needs from the OS notification system. The application
/// layer talks to this interface, so tests can use a fake.
abstract class NotificationGateway {
  Future<bool> notificationsEnabled();
  Future<bool> requestNotificationsPermission();
  Future<bool> canScheduleExact();
  Future<void> openExactAlarmSettings();

  /// Chosen at scheduling time from the CURRENT permission state, because
  /// scheduling exact alarms after revocation fails (plugin docs).
  Future<ScheduleMode> currentMode();

  Future<void> scheduleDose({
    required int doseId,
    required int atUtcMs,
    required String title,
    required String body,
  });

  Future<void> scheduleSnooze({
    required int doseId,
    required int atUtcMs,
    required String title,
    required String body,
  });

  /// A plain notification (no action buttons) using the snooze id, so a later
  /// Taken cancels it.
  Future<void> showInfo({
    required int doseId,
    required String title,
    required String body,
  });

  /// Cancels both ids of one dose. Safe because they are one-shot
  /// notifications, never recurring anchors.
  Future<void> cancelDose(int doseId);
  Future<void> cancelSnooze(int doseId);

  Future<Set<int>> pendingIds();

  /// Only used by the confirmed full reset.
  Future<void> cancelAll();
}

/// flutter_local_notifications implementation (Android only in this project).
///
/// Timezone note (decision D11): every notification is scheduled as an
/// absolute UTC instant, computed by Dart's DateTime from the device's local
/// wall-clock time. That removes the need for a device-timezone-name package.
class LocalNotificationGateway implements NotificationGateway {
  LocalNotificationGateway({FlutterLocalNotificationsPlugin? plugin})
      : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;

  static const String _channelId = 'medilog_reminders';
  static const String _channelName = 'Medicine reminders';
  static const String _channelDescription =
      'Scheduled medicine reminders with Snooze and Taken actions';
  static const String _smallIcon = 'ic_stat_medilog';

  static bool _tzReady = false;
  static void _ensureTimezoneData() {
    if (_tzReady) return;
    tzdata.initializeTimeZones();
    // The plugin may read tz.local when validating dates; pin it to UTC
    // because we only ever pass absolute UTC instants.
    tz.setLocalLocation(tz.UTC);
    _tzReady = true;
  }

  /// Call once from main(), main isolate only. The notification-action isolate
  /// deliberately does NOT call this (it would re-register callbacks).
  Future<void> initialize({
    void Function(NotificationResponse response)? onResponse,
    void Function(NotificationResponse response)? onBackgroundResponse,
  }) async {
    _ensureTimezoneData();
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings(_smallIcon),
      ),
      onDidReceiveNotificationResponse: onResponse,
      onDidReceiveBackgroundNotificationResponse: onBackgroundResponse,
    );
  }

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

  // Lock-screen privacy: private visibility. The notification text is also
  // generic by default (see NotificationTexts).
  static final AndroidNotificationDetails _withActions = AndroidNotificationDetails(
    _channelId,
    _channelName,
    channelDescription: _channelDescription,
    importance: Importance.max,
    priority: Priority.high,
    category: AndroidNotificationCategory.reminder,
    visibility: NotificationVisibility.private,
    autoCancel: true,
    actions: <AndroidNotificationAction>[
      AndroidNotificationAction(
        kActionSnooze,
        'Snooze 10 min',
        showsUserInterface: false,
        cancelNotification: true,
      ),
      AndroidNotificationAction(
        kActionTaken,
        'Taken',
        showsUserInterface: false,
        cancelNotification: true,
      ),
    ],
  );

  static final AndroidNotificationDetails _plain = AndroidNotificationDetails(
    _channelId,
    _channelName,
    channelDescription: _channelDescription,
    importance: Importance.max,
    priority: Priority.high,
    category: AndroidNotificationCategory.reminder,
    visibility: NotificationVisibility.private,
    autoCancel: true,
  );

  /// Absolute instant as a UTC TZDateTime (milliseconds are dropped).
  tz.TZDateTime _instant(int epochMs) {
    final u = DateTime.fromMillisecondsSinceEpoch(epochMs, isUtc: true);
    return tz.TZDateTime.utc(u.year, u.month, u.day, u.hour, u.minute, u.second);
  }

  @override
  Future<bool> notificationsEnabled() async =>
      (await _android?.areNotificationsEnabled()) ?? false;

  @override
  Future<bool> requestNotificationsPermission() async =>
      (await _android?.requestNotificationsPermission()) ?? false;

  @override
  Future<bool> canScheduleExact() async =>
      (await _android?.canScheduleExactNotifications()) ?? false;

  @override
  Future<void> openExactAlarmSettings() async {
    await _android?.requestExactAlarmsPermission();
  }

  @override
  Future<ScheduleMode> currentMode() async =>
      (await canScheduleExact()) ? ScheduleMode.exact : ScheduleMode.inexact;

  Future<AndroidScheduleMode> _androidMode() async =>
      (await currentMode()) == ScheduleMode.exact
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle;

  @override
  Future<void> scheduleDose({
    required int doseId,
    required int atUtcMs,
    required String title,
    required String body,
  }) async {
    _ensureTimezoneData();
    await _plugin.zonedSchedule(
      id: regularNotificationId(doseId),
      title: title,
      body: body,
      scheduledDate: _instant(atUtcMs),
      notificationDetails: NotificationDetails(android: _withActions),
      androidScheduleMode: await _androidMode(),
      payload: payloadForDose(doseId),
    );
  }

  @override
  Future<void> scheduleSnooze({
    required int doseId,
    required int atUtcMs,
    required String title,
    required String body,
  }) async {
    _ensureTimezoneData();
    // Same id every time: a repeated snooze REPLACES, never duplicates.
    await _plugin.zonedSchedule(
      id: snoozeNotificationId(doseId),
      title: title,
      body: body,
      scheduledDate: _instant(atUtcMs),
      notificationDetails: NotificationDetails(android: _withActions),
      androidScheduleMode: await _androidMode(),
      payload: payloadForDose(doseId),
    );
  }

  @override
  Future<void> showInfo({
    required int doseId,
    required String title,
    required String body,
  }) async {
    await _plugin.show(
      id: snoozeNotificationId(doseId),
      title: title,
      body: body,
      notificationDetails: NotificationDetails(android: _plain),
      payload: payloadForDose(doseId),
    );
  }

  @override
  Future<void> cancelDose(int doseId) async {
    await _plugin.cancel(id: regularNotificationId(doseId));
    await _plugin.cancel(id: snoozeNotificationId(doseId));
  }

  @override
  Future<void> cancelSnooze(int doseId) async {
    await _plugin.cancel(id: snoozeNotificationId(doseId));
  }

  @override
  Future<Set<int>> pendingIds() async {
    final pending = await _plugin.pendingNotificationRequests();
    return {for (final p in pending) p.id};
  }

  @override
  Future<void> cancelAll() async {
    await _plugin.cancelAll();
  }
}

/// Never log health information. Log only the exception type.
String safeError(Object e) => e.runtimeType.toString();

void logSafe(String what, Object e) {
  debugPrint('MediLog: $what (${safeError(e)})');
}
