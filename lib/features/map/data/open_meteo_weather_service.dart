import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import '../../../core/constants/app_constants.dart';
import '../../auth/presentation/auth_providers.dart';
import '../presentation/providers/map_providers.dart';

class WeatherSnapshot {
  const WeatherSnapshot({
    required this.precipitationMm,
    required this.weatherCode,
  });

  final double precipitationMm;
  final int weatherCode;

  bool get isRaining => precipitationMm > 0.1 || weatherCode >= 51;

  String get label {
    if (weatherCode >= 95) return 'Badai Petir';
    if (weatherCode >= 80) return 'Hujan Lebat';
    if (weatherCode >= 61 || precipitationMm >= 2.5) return 'Hujan';
    if (weatherCode >= 51 || precipitationMm > 0) return 'Gerimis';
    if (weatherCode >= 1 && weatherCode <= 3) return 'Berawan';
    return 'Cerah';
  }

  static WeatherSnapshot? tryParseOpenMeteo(String body) {
    try {
      final map = jsonDecode(body) as Map<String, dynamic>;
      final current = map['current'] as Map<String, dynamic>?;
      if (current == null) return null;
      return WeatherSnapshot(
        precipitationMm:
            (current['precipitation'] as num?)?.toDouble() ?? 0.0,
        weatherCode: (current['weather_code'] as num?)?.toInt() ?? 0,
      );
    } catch (_) {
      return null;
    }
  }
}

/// Mengambil data curah hujan terkini dari Open-Meteo (gratis, tanpa API key).
class OpenMeteoWeatherService {
  OpenMeteoWeatherService({http.Client? client})
      : _client = client ?? http.Client();

  final http.Client _client;

  Future<WeatherSnapshot?> fetchCurrentWeather(LatLng location) async {
    final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
      'latitude': location.latitude.toStringAsFixed(4),
      'longitude': location.longitude.toStringAsFixed(4),
      'current': 'precipitation,weather_code',
      'timezone': 'auto',
    });

    final response = await _client
        .get(uri)
        .timeout(const Duration(seconds: 8));
    if (response.statusCode != 200) return null;
    return WeatherSnapshot.tryParseOpenMeteo(response.body);
  }
}

final weatherServiceProvider = Provider<OpenMeteoWeatherService>(
  (ref) => OpenMeteoWeatherService(),
);

final currentWeatherProvider = FutureProvider<WeatherSnapshot?>((ref) async {
  // Jangan lakukan HTTP request eksternal pada mode demo/test.
  final isDemo = ref.watch(isMockBackendProvider);
  if (isDemo) {
    return const WeatherSnapshot(precipitationMm: 3.2, weatherCode: 63);
  }
  final location =
      ref.watch(userLocationProvider).asData?.value ??
      AppConstants.defaultCenter;
  try {
    return await ref
        .read(weatherServiceProvider)
        .fetchCurrentWeather(location);
  } catch (_) {
    return null;
  }
});
