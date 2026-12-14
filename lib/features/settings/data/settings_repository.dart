import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/app_constants.dart';
import '../domain/app_settings.dart';

class SettingsRepository {
  SettingsRepository(this._prefs);

  final SharedPreferences? _prefs;

  AppSettings load() {
    if (_prefs == null) return const AppSettings();
    final themeIndex = _prefs.getInt(AppConstants.prefThemeMode);
    final themeMode =
        (themeIndex != null &&
            themeIndex >= 0 &&
            themeIndex < ThemeMode.values.length)
        ? ThemeMode.values[themeIndex]
        : ThemeMode.system;
    final localeCode =
        _prefs.getString(AppConstants.prefLocaleCode) ?? 'id';
    final showHeatmap =
        _prefs.getBool(AppConstants.prefShowHeatmap) ?? false;
    final alertsEnabled =
        _prefs.getBool(AppConstants.prefAlertsEnabled) ?? false;
    final alertTopic = _prefs.getString(AppConstants.prefAlertTopic);

    return AppSettings(
      themeMode: themeMode,
      localeCode: localeCode,
      showHeatmap: showHeatmap,
      alertsEnabled: alertsEnabled,
      alertTopic: alertTopic,
    );
  }

  Future<void> saveThemeMode(ThemeMode mode) async {
    await _prefs?.setInt(AppConstants.prefThemeMode, mode.index);
  }

  Future<void> saveLocaleCode(String code) async {
    await _prefs?.setString(AppConstants.prefLocaleCode, code);
  }

  Future<void> saveShowHeatmap(bool value) async {
    await _prefs?.setBool(AppConstants.prefShowHeatmap, value);
  }

  Future<void> saveAlertSettings({
    required bool enabled,
    String? topic,
  }) async {
    await _prefs?.setBool(AppConstants.prefAlertsEnabled, enabled);
    if (topic == null || topic.isEmpty) {
      await _prefs?.remove(AppConstants.prefAlertTopic);
    } else {
      await _prefs?.setString(AppConstants.prefAlertTopic, topic);
    }
  }
}
