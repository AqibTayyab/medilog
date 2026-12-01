/// A medicine as entered by the user. Immutable.
class Medicine {
  const Medicine({
    required this.id,
    required this.name,
    required this.doseText,
    required this.notes,
    required this.archived,
    required this.createdAtUtc,
    required this.updatedAtUtc,
  });

  final int id;
  final String name;
  final String doseText;
  final String notes;
  final bool archived;
  final int createdAtUtc;
  final int updatedAtUtc;

  factory Medicine.fromMap(Map<String, Object?> m) => Medicine(
        id: m['id'] as int,
        name: m['name'] as String,
        doseText: m['dose_text'] as String,
        notes: m['notes'] as String,
        archived: (m['archived'] as int) == 1,
        createdAtUtc: m['created_at_utc'] as int,
        updatedAtUtc: m['updated_at_utc'] as int,
      );
}

/// A medicine plus how many (non-deleted) reminders it has. Used by the
/// Medicines tab.
class MedicineSummary {
  const MedicineSummary({required this.medicine, required this.reminderCount});

  final Medicine medicine;
  final int reminderCount;
}
