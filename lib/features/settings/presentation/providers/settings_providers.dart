import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/services/notification_service.dart';
import '../../../../core/services/preferences_provider.dart';
import '../../../map/presentation/providers/map_providers.dart';
import '../../data/settings_repository.dart';
import '../../domain/app_settings.dart';

final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return SettingsRepository(prefs);
});

class SettingsNotifier extends Notifier<AppSettings> {
  @override
  AppSettings build() {
    return ref.read(settingsRepositoryProvider).load();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = state.copyWith(themeMode: mode);
    await ref.read(settingsRepositoryProvider).saveThemeMode(mode);
  }

  Future<void> setLocaleCode(String code) async {
    state = state.copyWith(localeCode: code);
    await ref.read(settingsRepositoryProvider).saveLocaleCode(code);
  }

  Future<void> setShowHeatmap(bool value) async {
    state = state.copyWith(showHeatmap: value);
    await ref.read(settingsRepositoryProvider).saveShowHeatmap(value);
  }

  Future<void> toggleFloodAlerts(bool enable) async {
    final notifService = ref.read(notificationServiceProvider);
    final repo = ref.read(settingsRepositoryProvider);

    if (!enable) {
      await notifService.disableAreaAlerts(state.alertTopic);
      state = state.copyWith(alertsEnabled: false, clearAlertTopic: true);
      await repo.saveAlertSettings(enabled: false);
      return;
    }

    final location =
        ref.read(userLocationProvider).asData?.value ??
        AppConstants.defaultCenter;
    final topic = await notifService.enableAreaAlerts(
      location,
      previousTopic: state.alertTopic,
    );
    state = state.copyWith(alertsEnabled: true, alertTopic: topic);
    await repo.saveAlertSettings(enabled: true, topic: topic);
  }
}

final settingsProvider = NotifierProvider<SettingsNotifier, AppSettings>(
  SettingsNotifier.new,
);
