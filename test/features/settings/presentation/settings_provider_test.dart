import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:peta_banjir/core/services/notification_service.dart';
import 'package:peta_banjir/core/services/preferences_provider.dart';
import 'package:peta_banjir/features/settings/presentation/providers/settings_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('SettingsNotifier', () {
    test('menyimpan tema, heatmap, dan notifikasi area ke SharedPreferences', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          notificationServiceProvider.overrideWithValue(NoopNotificationService()),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(settingsProvider.notifier);
      await notifier.setThemeMode(ThemeMode.dark);
      await notifier.setShowHeatmap(true);
      await notifier.toggleFloodAlerts(true);

      final state = container.read(settingsProvider);
      expect(state.themeMode, ThemeMode.dark);
      expect(state.showHeatmap, isTrue);
      expect(state.alertsEnabled, isTrue);
      expect(state.alertTopic, startsWith('flood_alerts_'));

      await notifier.toggleFloodAlerts(false);
      expect(container.read(settingsProvider).alertsEnabled, isFalse);
      expect(container.read(settingsProvider).alertTopic, isNull);
    });
  });
}
