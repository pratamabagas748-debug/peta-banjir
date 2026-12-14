import 'package:flutter/foundation.dart';

import '../../firebase_options.dart';

/// Mengecek apakah `lib/firebase_options.dart` sudah berisi konfigurasi nyata
/// hasil `flutterfire configure` (tanpa bergantung pada field kustom).
bool hasConfiguredFirebaseOptions() {
  if (kIsWeb) return false;
  try {
    return DefaultFirebaseOptions.currentPlatform.apiKey.trim().isNotEmpty;
  } catch (_) {
    return false;
  }
}
