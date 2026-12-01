import 'dart:ui' as ui;

import '../application/action_processor.dart';
import '../application/dose_coordinator.dart';
import '../application/horizon_service.dart';
import '../application/notification_texts.dart';
import '../application/reminder_coordinator.dart';
import '../core/clock.dart';
import '../data/database/database_service.dart';
import '../data/repositories/dose_repository.dart';
import '../data/repositories/medicine_repository.dart';
import '../data/repositories/meta_repository.dart';
import '../data/repositories/reminder_repository.dart';
import '../services/notification_gateway.dart';
import 'refresh_signal.dart';

/// Composition root: builds every dependency once and wires them with
/// constructor injection. The UI isolate and the notification-action isolate
/// each build their own instance with [create] (isolates share no memory).
class AppDependencies {
  AppDependencies._({
    required this.clock,
    required this.database,
    required this.medicines,
    required this.reminders,
    required this.doses,
    required this.meta,
    required this.gateway,
    required this.horizon,
    required this.doseCoordinator,
    required this.reminderCoordinator,
    required this.actionProcessor,
    required this.refresh,
  });

  final Clock clock;
  final DatabaseService database;
  final MedicineRepository medicines;
  final ReminderRepository reminders;
  final DoseRepository doses;
  final MetaRepository meta;
  final LocalNotificationGateway gateway;
  final HorizonService horizon;
  final DoseCoordinator doseCoordinator;
  final ReminderCoordinator reminderCoordinator;
  final ActionProcessor actionProcessor;
  final RefreshSignal refresh;

  /// Follows the device's 12/24-hour setting (works without a BuildContext, so
  /// the background isolate can format times too).
  static bool deviceUses24Hour() => ui.PlatformDispatcher.instance.alwaysUse24HourFormat;

  static AppDependencies create({Clock clock = const SystemClock()}) {
    final database = DatabaseService();
    final medicines = MedicineRepository(database);
    final reminders = ReminderRepository(database);
    final doses = DoseRepository(database);
    final meta = MetaRepository(database);
    final gateway = LocalNotificationGateway();
    final texts = NotificationTexts(meta);
    final horizon = HorizonService(
      doses: doses,
      reminders: reminders,
      meta: meta,
      gateway: gateway,
      texts: texts,
      clock: clock,
    );
    final doseCoordinator = DoseCoordinator(
      doses: doses,
      reminders: reminders,
      gateway: gateway,
      horizon: horizon,
      texts: texts,
      clock: clock,
      use24Hour: deviceUses24Hour,
    );
    final reminderCoordinator = ReminderCoordinator(
      database: database,
      medicines: medicines,
      reminders: reminders,
      doses: doses,
      meta: meta,
      gateway: gateway,
      horizon: horizon,
      clock: clock,
    );
    return AppDependencies._(
      clock: clock,
      database: database,
      medicines: medicines,
      reminders: reminders,
      doses: doses,
      meta: meta,
      gateway: gateway,
      horizon: horizon,
      doseCoordinator: doseCoordinator,
      reminderCoordinator: reminderCoordinator,
      actionProcessor: ActionProcessor(doseCoordinator: doseCoordinator),
      refresh: RefreshSignal(),
    );
  }
}
