import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:peta_banjir/core/errors/app_failure.dart';
import 'package:peta_banjir/features/map/data/flood_report_dto.dart';
import 'package:peta_banjir/features/map/data/mock_flood_report_repository.dart';
import 'package:peta_banjir/features/map/domain/flood_report.dart';
import 'package:peta_banjir/features/map/domain/flood_report_repository.dart';
import 'package:peta_banjir/features/map/domain/flood_severity.dart';
import 'package:peta_banjir/features/map/domain/report_filter.dart';

void main() {
  group('MockFloodReportRepository', () {
    late MockFloodReportRepository repository;

    setUp(() {
      repository = MockFloodReportRepository(initialReports: const []);
    });

    test('createReport menyimpan laporan dan memunculkannya di stream', () async {
      final created = await repository.createReport(
        CreateReportParams(
          userId: 'user-1',
          latitude: -6.2,
          longitude: 106.8,
          waterLevelCm: 85,
          description: 'Banjir setinggi paha di perempatan.',
          photoFiles: [File('dummy.jpg')],
        ),
      );

      expect(created.severity, FloodSeverity.heavy);
      expect(created.status, ReportStatus.active);
      expect(created.confirmCount, 1);

      final items = await repository.watchReports(const ReportFilter()).first;
      expect(items.length, 1);
      expect(items.first.id, created.id);
    });

    test('confirmReport membatasi maksimal 1 konfirmasi per pengguna', () async {
      final report = await repository.createReport(
        CreateReportParams(
          userId: 'creator-1',
          latitude: -6.2,
          longitude: 106.8,
          waterLevelCm: 40,
          description: 'Genangan sedang di depan sekolah.',
          photoFiles: [File('dummy.jpg')],
        ),
      );

      await repository.confirmReport(
        reportId: report.id,
        userId: 'voter-1',
        type: ConfirmationType.stillFlooded,
      );

      final updated = (await repository.watchReports(const ReportFilter()).first)
          .first;
      expect(updated.confirmCount, 2);

      expect(
        () => repository.confirmReport(
          reportId: report.id,
          userId: 'voter-1',
          type: ConfirmationType.receded,
        ),
        throwsA(isA<ValidationFailure>()),
      );
    });

    test('konfirmasi Sudah surut >= 3 kali dan > confirmCount menandai surut', () async {
      final report = await repository.createReport(
        CreateReportParams(
          userId: 'creator-1',
          latitude: -6.2,
          longitude: 106.8,
          waterLevelCm: 35,
          description: 'Air mulai naik di jalan lingkungan.',
          photoFiles: [File('dummy.jpg')],
        ),
      );

      for (var i = 1; i <= 3; i++) {
        await repository.confirmReport(
          reportId: report.id,
          userId: 'voter-$i',
          type: ConfirmationType.receded,
        );
      }

      final updated = (await repository.watchReports(const ReportFilter()).first)
          .first;
      expect(updated.recedeCount, 3);
      expect(updated.status, ReportStatus.receded);
    });

    test('updateReportStatus dan deleteReport berfungsi dengan benar', () async {
      final report = await repository.createReport(
        CreateReportParams(
          userId: 'owner-1',
          latitude: -6.2,
          longitude: 106.8,
          waterLevelCm: 20,
          description: 'Genangan ringan di depan gang.',
          photoFiles: [File('dummy.jpg')],
        ),
      );

      await repository.updateReportStatus(
        reportId: report.id,
        status: ReportStatus.receded,
      );

      final mine = await repository.watchUserReports('owner-1').first;
      expect(mine.single.status, ReportStatus.receded);

      await repository.updateReportDetails(
        reportId: report.id,
        waterLevelCm: 82,
        description: 'Air naik drastis setinggi paha.',
      );
      final edited = await repository.watchUserReports('owner-1').first;
      expect(edited.single.waterLevelCm, 82);
      expect(edited.single.severity, FloodSeverity.heavy);
      expect(edited.single.description, 'Air naik drastis setinggi paha.');

      await repository.deleteReport(reportId: report.id);
      final afterDelete = await repository.watchUserReports('owner-1').first;
      expect(afterDelete, isEmpty);
    });

    test(
      'laporan > 24 jam yang baru dikonfirmasi Masih banjir tetap muncul di filter 24 jam',
      () async {
        final now = DateTime.now();
        final ongoing = FloodReport(
          id: 'ongoing-1',
          userId: 'u1',
          latitude: -6.2,
          longitude: 106.8,
          geohash: 'qqguw2',
          waterLevelCm: 80,
          severity: FloodSeverity.heavy,
          description: 'Banjir masih bertahan sejak kemarin.',
          photoUrls: const ['mock://test'],
          status: ReportStatus.active,
          confirmCount: 4,
          recedeCount: 0,
          createdAt: now.subtract(const Duration(hours: 28)),
          updatedAt: now.subtract(const Duration(minutes: 30)),
          lastConfirmedAt: now.subtract(const Duration(minutes: 30)),
        );

        final repo = MockFloodReportRepository(initialReports: [ongoing]);
        final visible = await repo
            .watchReports(
              const ReportFilter(timeRange: TimeRangeFilter.hours24),
            )
            .first;

        expect(visible.length, 1);
        expect(visible.first.id, 'ongoing-1');
      },
    );
  });

  group('FloodReportDto', () {
    test('toJson dan fromMap menjaga integritas seluruh field', () {
      final now = DateTime.utc(2026, 12, 9, 10, 30);
      final report = FloodReport(
        id: 'rep-123',
        userId: 'usr-1',
        latitude: -6.21,
        longitude: 106.85,
        geohash: 'qqguw9z',
        waterLevelCm: 65,
        severity: FloodSeverity.moderate,
        description: 'Banjir depan halte.',
        photoUrls: const ['https://example.com/1.jpg'],
        status: ReportStatus.active,
        confirmCount: 3,
        recedeCount: 1,
        createdAt: now,
        updatedAt: now,
        lastConfirmedAt: now,
      );

      final json = FloodReportDto.toJson(report);
      final restored = FloodReportDto.fromMap(json);

      expect(restored, report);
    });
  });
}
