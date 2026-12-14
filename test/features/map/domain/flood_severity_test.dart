import 'package:flutter_test/flutter_test.dart';
import 'package:peta_banjir/core/utils/distance_util.dart';
import 'package:peta_banjir/core/utils/geohash_util.dart';
import 'package:peta_banjir/features/map/domain/flood_report.dart';
import 'package:peta_banjir/features/map/domain/flood_severity.dart';

void main() {
  group('FloodSeverity.fromWaterLevel', () {
    test('mengembalikan Ringan untuk ketinggian < 30 cm', () {
      expect(FloodSeverity.fromWaterLevel(5), FloodSeverity.light);
      expect(FloodSeverity.fromWaterLevel(29), FloodSeverity.light);
    });

    test('mengembalikan Sedang untuk ketinggian 30–70 cm', () {
      expect(FloodSeverity.fromWaterLevel(30), FloodSeverity.moderate);
      expect(FloodSeverity.fromWaterLevel(50), FloodSeverity.moderate);
      expect(FloodSeverity.fromWaterLevel(70), FloodSeverity.moderate);
    });

    test('mengembalikan Berat untuk ketinggian > 70 cm', () {
      expect(FloodSeverity.fromWaterLevel(71), FloodSeverity.heavy);
      expect(FloodSeverity.fromWaterLevel(150), FloodSeverity.heavy);
    });
  });

  group('FloodReport auto-expiry 24 jam', () {
    test('laporan aktif menjadi receded setelah 24 jam tanpa konfirmasi', () {
      final created = DateTime.utc(2026, 12, 1, 8, 0);
      final report = FloodReport(
        id: 'r1',
        userId: 'u1',
        latitude: -6.2,
        longitude: 106.8,
        geohash: 'qqguw2',
        waterLevelCm: 50,
        severity: FloodSeverity.moderate,
        description: 'Banjir di jalan utama',
        photoUrls: const ['mock://test'],
        status: ReportStatus.active,
        confirmCount: 1,
        recedeCount: 0,
        createdAt: created,
        updatedAt: created,
        lastConfirmedAt: created,
      );

      final before24h = created.add(const Duration(hours: 23, minutes: 59));
      final at24h = created.add(const Duration(hours: 24));

      expect(report.isExpired(now: before24h), isFalse);
      expect(report.effectiveStatus(now: before24h), ReportStatus.active);

      expect(report.isExpired(now: at24h), isTrue);
      expect(report.effectiveStatus(now: at24h), ReportStatus.receded);
    });
  });

  group('GeohashUtil & DistanceUtil', () {
    test('GeohashUtil menghasilkan panjang karakter sesuai presisi', () {
      final hash = GeohashUtil.encode(-6.175392, 106.827153, precision: 7);
      expect(hash.length, 7);
      expect(hash.startsWith('qqg'), isTrue);
    });

    test('DistanceUtil menghitung dan memformat jarak dengan benar', () {
      final samePoint = DistanceUtil.metersBetween(-6.2, 106.8, -6.2, 106.8);
      expect(samePoint, closeTo(0, 0.001));
      expect(DistanceUtil.formatDistance(420), '420 m');
      expect(DistanceUtil.formatDistance(1500), '1,5 km');
    });
  });
}
