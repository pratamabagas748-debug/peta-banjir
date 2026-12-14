import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Provider [SharedPreferences] yang di-override pada `main.dart` saat startup.
final sharedPreferencesProvider = Provider<SharedPreferences?>((ref) => null);
