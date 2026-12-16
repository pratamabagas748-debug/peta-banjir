import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import '../../../core/config/app_config.dart';
import '../../../core/errors/app_failure.dart';
import '../../auth/presentation/auth_providers.dart';

class PlaceSearchResult {
  const PlaceSearchResult({
    required this.displayName,
    required this.location,
  });

  final String displayName;
  final LatLng location;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is PlaceSearchResult &&
        other.displayName == displayName &&
        other.location == location;
  }

  @override
  int get hashCode => Object.hash(displayName, location);
}

/// Pencarian lokasi & reverse geocoding Indonesia via OpenStreetMap Nominatim (tanpa API key).
class NominatimSearchService {
  NominatimSearchService({http.Client? client})
      : _client = client ?? http.Client();

  final http.Client _client;
  final Map<String, String?> _reverseCache = {};

  static String cacheKey(LatLng location) =>
      '${location.latitude.toStringAsFixed(3)},${location.longitude.toStringAsFixed(3)}';

  /// Mengubah koordinat menjadi nama kawasan/alamat administratif (dengan cache ~110 m).
  Future<String?> reverse(LatLng location) async {
    final key = cacheKey(location);
    if (_reverseCache.containsKey(key)) {
      return _reverseCache[key];
    }

    try {
      final uri = Uri.https('nominatim.openstreetmap.org', '/reverse', {
        'lat': location.latitude.toStringAsFixed(5),
        'lon': location.longitude.toStringAsFixed(5),
        'format': 'jsonv2',
        'zoom': '16',
        'addressdetails': '1',
      });
      final response = await _client
          .get(
            uri,
            headers: {
              'User-Agent':
                  '${AppConfig.appName}/${AppConfig.appVersion} (${AppConfig.osmUserAgentPackage})',
              'Accept-Language': 'id',
            },
          )
          .timeout(const Duration(seconds: 7));
      if (response.statusCode != 200) return null;
      final parsed = parseReverseAddress(response.body);
      if (_reverseCache.length > 60) {
        _reverseCache.clear();
      }
      _reverseCache[key] = parsed;
      return parsed;
    } catch (_) {
      return null;
    }
  }

  static String? parseReverseAddress(String body) {
    final data = jsonDecode(body);
    if (data is! Map<String, dynamic>) return null;
    final address = data['address'] as Map<String, dynamic>?;
    if (address == null) return data['display_name']?.toString();
    final parts = <String?>[
      address['neighbourhood']?.toString(),
      address['suburb']?.toString(),
      address['village']?.toString(),
      address['town']?.toString(),
      address['city']?.toString(),
      address['county']?.toString(),
      address['state']?.toString(),
    ].whereType<String>().where((part) => part.trim().isNotEmpty).toList();
    if (parts.isEmpty) return data['display_name']?.toString();
    return parts.toSet().take(4).join(', ');
  }

  Future<List<PlaceSearchResult>> search(String query) async {
    final trimmed = query.trim();
    if (trimmed.length < 3) return const [];

    try {
      final uri = Uri.https('nominatim.openstreetmap.org', '/search', {
        'q': trimmed,
        'format': 'jsonv2',
        'countrycodes': 'id',
        'limit': '6',
      });

      final response = await _client
          .get(
            uri,
            headers: {
              'User-Agent':
                  '${AppConfig.appName}/${AppConfig.appVersion} (${AppConfig.osmUserAgentPackage})',
              'Accept-Language': 'id',
            },
          )
          .timeout(const Duration(seconds: 8));

      if (response.statusCode != 200) {
        throw const NetworkFailure(
          'Layanan pencarian alamat sedang sibuk. Coba lagi sebentar.',
        );
      }

      return parseResults(response.body);
    } catch (e) {
      throw mapToAppFailure(e);
    }
  }

  static List<PlaceSearchResult> parseResults(String body) {
    final decoded = jsonDecode(body);
    if (decoded is! List) return const [];
    final results = <PlaceSearchResult>[];

    for (final item in decoded) {
      if (item is! Map<String, dynamic>) continue;
      final lat = double.tryParse(item['lat']?.toString() ?? '');
      final lon = double.tryParse(item['lon']?.toString() ?? '');
      final name = item['display_name']?.toString() ?? '';
      if (lat == null || lon == null || name.isEmpty) continue;
      results.add(
        PlaceSearchResult(
          displayName: name,
          location: LatLng(lat, lon),
        ),
      );
    }
    return results;
  }
}

final nominatimSearchServiceProvider = Provider<NominatimSearchService>(
  (ref) => NominatimSearchService(),
);

/// Provider nama area berdasarkan kunci koordinat 3 desimal (~110 m).
final areaNameProvider = FutureProvider.family<String?, String>((ref, key) async {
  if (ref.watch(isMockBackendProvider)) {
    return null;
  }
  final parts = key.split(',');
  if (parts.length != 2) return null;
  final lat = double.tryParse(parts[0]);
  final lon = double.tryParse(parts[1]);
  if (lat == null || lon == null) return null;
  return ref.read(nominatimSearchServiceProvider).reverse(LatLng(lat, lon));
});
