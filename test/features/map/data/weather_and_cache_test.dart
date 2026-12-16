import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:peta_banjir/core/services/notification_service.dart';
import 'package:peta_banjir/features/map/data/local_reports_cache.dart';
import 'package:peta_banjir/features/map/data/nominatim_search_service.dart';
import 'package:peta_banjir/features/map/data/open_meteo_weather_service.dart';
import 'package:peta_banjir/features/map/domain/flood_report.dart';
import 'package:peta_banjir/features/map/domain/flood_severity.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('WeatherSnapshot.tryParseOpenMeteo', () {
    test('mem-parsing respons JSON Open-Meteo dengan benar', () {
      const json = '{"current":{"precipitation":4.5,"weather_code":63}}';
      final snapshot = WeatherSnapshot.tryParseOpenMeteo(json);

      expect(snapshot, isNotNull);
      expect(snapshot!.precipitationMm, 4.5);
      expect(snapshot.isRaining, isTrue);
      expect(snapshot.label, 'Hujan');
    });

    test('mengembalikan null untuk payload invalid', () {
      expect(WeatherSnapshot.tryParseOpenMeteo('invalid-json'), isNull);
    });
  });

  group('LocalReportsCache', () {
    test('menyimpan dan memuat ulang laporan dari SharedPreferences', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final cache = LocalReportsCache(prefs);
      final now = DateTime.utc(2026, 12, 9, 12, 0);

      final report = FloodReport(
        id: 'c1',
        userId: 'u1',
        latitude: -6.2,
        longitude: 106.8,
        geohash: 'qqguw2',
        waterLevelCm: 55,
        severity: FloodSeverity.moderate,
        description: 'Banjir offline cache test.',
        photoUrls: const [],
        status: ReportStatus.active,
        confirmCount: 1,
        recedeCount: 0,
        createdAt: now,
        updatedAt: now,
        lastConfirmedAt: now,
      );

      await cache.saveReports([report]);
      final loaded = cache.loadReports();

      expect(loaded, [report]);
    });
  });

  group('FcmNotificationService', () {
    test('menghasilkan topic geohash presisi 4 yang konsisten', () {
      final topic = FcmNotificationService.topicForLocation(
        const LatLng(-6.175392, 106.827153),
      );
      expect(topic, 'flood_alerts_qqgu');
    });
  });

  group('NominatimSearchService', () {
    test('mem-parsing daftar hasil pencarian Nominatim Indonesia', () {
      const payload =
          '[{"display_name":"Kemang, Jakarta Selatan","lat":"-6.2608","lon":"106.8136"}]';
      final results = NominatimSearchService.parseResults(payload);

      expect(results.length, 1);
      expect(results.first.displayName, 'Kemang, Jakarta Selatan');
      expect(results.first.location.latitude, closeTo(-6.2608, 0.0001));
      expect(results.first.location.longitude, closeTo(106.8136, 0.0001));
    });

    test('mem-parsing reverse geocoding dan cacheKey 3 desimal', () {
      const reversePayload =
          '{"address":{"suburb":"Kampung Melayu","city":"Jakarta Timur","state":"DKI Jakarta"}}';
      expect(
        NominatimSearchService.parseReverseAddress(reversePayload),
        'Kampung Melayu, Jakarta Timur, DKI Jakarta',
      );
      expect(
        NominatimSearchService.cacheKey(const LatLng(-6.22458, 106.86329)),
        '-6.225,106.863',
      );
    });
  });
}
