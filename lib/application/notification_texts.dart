import '../data/models/dose_log.dart';
import '../data/repositories/meta_repository.dart';

class NotificationText {
  const NotificationText(this.title, this.body);

  final String title;
  final String body;
}

/// Lock-screen privacy: generic text by default. Showing the medicine name is
/// an optional in-app setting (Settings > Privacy).
class NotificationTexts {
  NotificationTexts(this._meta);

  final MetaRepository _meta;

  Future<bool> showNames() async => (await _meta.get(MetaKeys.showNames)) == '1';

  Future<NotificationText> forDose(DoseLog dose) async {
    if (!await showNames()) {
      return const NotificationText('MediLog reminder', 'A scheduled item is due.');
    }
    final body = dose.doseSnapshot.trim().isEmpty ? 'Scheduled reminder' : dose.doseSnapshot;
    return NotificationText(dose.nameSnapshot, body);
  }
}
