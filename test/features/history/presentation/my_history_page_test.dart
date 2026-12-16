import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:peta_banjir/features/auth/presentation/auth_providers.dart';
import 'package:peta_banjir/features/history/presentation/pages/my_history_page.dart';
import 'package:peta_banjir/features/map/data/map_repository_providers.dart';
import 'package:peta_banjir/features/map/data/mock_flood_report_repository.dart';
import 'package:peta_banjir/features/map/domain/flood_report.dart';
import 'package:peta_banjir/features/map/domain/flood_severity.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  testWidgets('MyHistoryPage menampilkan laporan milik user dan mengubah status surut', (
    tester,
  ) async {
    final now = DateTime.now();
    final repo = MockFloodReportRepository(
      initialReports: [
        FloodReport(
          id: 'mine-1',
          userId: 'demo-warga-001',
          latitude: -6.2,
          longitude: 106.8,
          geohash: 'qqguw2',
          waterLevelCm: 45,
          severity: FloodSeverity.moderate,
          description: 'Banjir di depan kompleks perumahan.',
          photoUrls: const [],
          status: ReportStatus.active,
          confirmCount: 2,
          recedeCount: 0,
          createdAt: now,
          updatedAt: now,
          lastConfirmedAt: now,
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          isMockBackendProvider.overrideWithValue(true),
          floodReportRepositoryProvider.overrideWithValue(repo),
        ],
        child: const MaterialApp(home: MyHistoryPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Banjir di depan kompleks perumahan.'), findsOneWidget);
    expect(find.text('Tandai Surut'), findsOneWidget);

    await tester.tap(find.text('Tandai Surut'));
    await tester.pumpAndSettle();

    expect(find.text('Aktifkan Lagi'), findsOneWidget);
  });
}
