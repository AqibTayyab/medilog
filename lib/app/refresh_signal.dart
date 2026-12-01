import 'package:flutter/foundation.dart';

/// A tiny "data changed, please reload" signal. View models listen to it.
/// The notification-action isolate cannot call into the UI isolate, so the UI
/// also bumps this on resume and every few seconds while visible.
class RefreshSignal extends ChangeNotifier {
  void bump() => notifyListeners();
}
