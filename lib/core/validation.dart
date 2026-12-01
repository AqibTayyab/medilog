/// Form validation. Limits mirror the CHECK constraints in the schema.

const int kNameMax = 80;
const int kDoseMax = 80;
const int kNotesMax = 500;

String? validateMedicineName(String? value) {
  final v = (value ?? '').trim();
  if (v.isEmpty) return 'Enter a medicine name';
  if (v.length > kNameMax) return 'Use $kNameMax characters or fewer';
  return null;
}

String? validateDoseText(String? value) {
  if ((value ?? '').length > kDoseMax) return 'Use $kDoseMax characters or fewer';
  return null;
}

String? validateNotes(String? value) {
  if ((value ?? '').length > kNotesMax) return 'Use $kNotesMax characters or fewer';
  return null;
}

class ValidationException implements Exception {
  const ValidationException(this.message);
  final String message;

  @override
  String toString() => message;
}
