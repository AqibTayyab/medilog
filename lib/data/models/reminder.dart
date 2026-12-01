/// A recurring time + weekday pattern for one medicine.
class Reminder {
  const Reminder({
    required this.id,
    required this.medicineId,
    required this.hour,
    required this.minute,
    required this.weekdayMask,
    required this.enabled,
    required this.deletedAtUtc,
    required this.version,
  });

  final int id;
  final int medicineId;
  final int hour;
  final int minute;
  final int weekdayMask;
  final bool enabled;
  final int? deletedAtUtc;

  /// Bumped when time or weekdays change. Doses remember the version they were
  /// generated from, so actions on old notifications can be recognised as stale.
  final int version;

  bool get isDeleted => deletedAtUtc != null;

  factory Reminder.fromMap(Map<String, Object?> m) => Reminder(
        id: m['id'] as int,
        medicineId: m['medicine_id'] as int,
        hour: m['hour'] as int,
        minute: m['minute'] as int,
        weekdayMask: m['weekday_mask'] as int,
        enabled: (m['enabled'] as int) == 1,
        deletedAtUtc: m['deleted_at_utc'] as int?,
        version: m['version'] as int,
      );
}

/// A reminder joined with its medicine's current name and dose text.
class ReminderWithMedicine {
  const ReminderWithMedicine({
    required this.reminder,
    required this.medicineName,
    required this.doseText,
    required this.medicineArchived,
  });

  final Reminder reminder;
  final String medicineName;
  final String doseText;
  final bool medicineArchived;

  int get id => reminder.id;
  int get medicineId => reminder.medicineId;

  /// Column aliases come from ReminderRepository._joinSelect.
  factory ReminderWithMedicine.fromMap(Map<String, Object?> m) =>
      ReminderWithMedicine(
        reminder: Reminder(
          id: m['r_id'] as int,
          medicineId: m['medicine_id'] as int,
          hour: m['hour'] as int,
          minute: m['minute'] as int,
          weekdayMask: m['weekday_mask'] as int,
          enabled: (m['enabled'] as int) == 1,
          deletedAtUtc: m['deleted_at_utc'] as int?,
          version: m['version'] as int,
        ),
        medicineName: m['m_name'] as String,
        doseText: m['m_dose'] as String,
        medicineArchived: (m['m_archived'] as int) == 1,
      );
}
