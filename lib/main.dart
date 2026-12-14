import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/config/app_config.dart';
import 'core/config/firebase_config_status.dart';
import 'core/services/preferences_provider.dart';
import 'features/auth/presentation/auth_providers.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID');
  final prefs = await SharedPreferences.getInstance();

  var useMockBackend =
      AppConfig.forceMockBackend || !hasConfiguredFirebaseOptions();

  if (!useMockBackend) {
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    } catch (_) {
      // Fallback ke mode demo bila konfigurasi native Firebase belum terpasang.
      useMockBackend = true;
    }
  }

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        isMockBackendProvider.overrideWithValue(useMockBackend),
      ],
      child: const PetaBanjirApp(),
    ),
  );
}
