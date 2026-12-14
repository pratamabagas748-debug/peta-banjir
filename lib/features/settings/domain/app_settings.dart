import 'package:flutter/material.dart';

/// Model pengaturan aplikasi yang bersifat immutable.
class AppSettings {
  const AppSettings({
    this.themeMode = ThemeMode.system,
    this.localeCode = 'id',
    this.showHeatmap = false,
    this.alertsEnabled = false,
    this.alertTopic,
  });

  final ThemeMode themeMode;
  final String localeCode;
  final bool showHeatmap;
  final bool alertsEnabled;
  final String? alertTopic;

  AppSettings copyWith({
    ThemeMode? themeMode,
    String? localeCode,
    bool? showHeatmap,
    bool? alertsEnabled,
    String? alertTopic,
    bool clearAlertTopic = false,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      localeCode: localeCode ?? this.localeCode,
      showHeatmap: showHeatmap ?? this.showHeatmap,
      alertsEnabled: alertsEnabled ?? this.alertsEnabled,
      alertTopic: clearAlertTopic ? null : (alertTopic ?? this.alertTopic),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AppSettings &&
        other.themeMode == themeMode &&
        other.localeCode == localeCode &&
        other.showHeatmap == showHeatmap &&
        other.alertsEnabled == alertsEnabled &&
        other.alertTopic == alertTopic;
  }

  @override
  int get hashCode => Object.hash(
    themeMode,
    localeCode,
    showHeatmap,
    alertsEnabled,
    alertTopic,
  );
}
