import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import '../../../core/config/app_config.dart';
import '../../../core/errors/app_failure.dart';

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

/// Pencarian lokasi/alamat di Indonesia melalui OpenStreetMap Nominatim (tanpa API key).
class NominatimSearchService {
  NominatimSearchService({http.Client? client})
      : _client = client ?? http.Client();

  final http.Client _client;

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
