import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:mocktail/mocktail.dart';
import 'package:peta_banjir/core/services/image_service.dart';
import 'package:peta_banjir/core/services/location_service.dart';
import 'package:peta_banjir/features/auth/presentation/auth_providers.dart';
import 'package:peta_banjir/features/map/data/map_repository_providers.dart';
import 'package:peta_banjir/features/map/data/mock_flood_report_repository.dart';
import 'package:peta_banjir/features/map/domain/report_filter.dart';
import 'package:peta_banjir/features/map/presentation/providers/map_providers.dart';
import 'package:peta_banjir/features/report/presentation/pages/create_report_page.dart';
import 'package:peta_banjir/features/report/presentation/providers/create_report_provider.dart';

class MockLocationService extends Mock implements LocationService {}

class MockImageService extends Mock implements ImageService {}

void main() {
  late MockLocationService mockLocationService;
  late MockImageService mockImageService;
  late MockFloodReportRepository mockReportRepository;

  setUp(() {
    mockLocationService = MockLocationService();
    mockImageService = MockImageService();
    mockReportRepository = MockFloodReportRepository(initialReports: const []);

    when(() => mockLocationService.getCurrentPosition()).thenAnswer(
      (_) async => const LatLng(-6.1754, 106.8272),
    );
  });

  Widget buildSubject(ProviderContainer? existingContainer) {
    return ProviderScope(
      overrides: [
        isMockBackendProvider.overrideWithValue(true),
        enableMapTilesProvider.overrideWithValue(false),
        locationServiceProvider.overrideWithValue(mockLocationService),
        imageServiceProvider.overrideWithValue(mockImageService),
        floodReportRepositoryProvider.overrideWithValue(mockReportRepository),
      ],
      child: const MaterialApp(home: CreateReportPage()),
    );
  }

  testWidgets(
    'Form Lapor Banjir memvalidasi input, memperbarui severity, dan mengirim laporan',
    (tester) async {
      await tester.pumpWidget(buildSubject(null));
      await tester.pumpAndSettle();

      // 1. Pilih preset ketinggian air "Pinggang (90 cm)" -> badge Berat • 90 cm.
      final presetChip = find.text('Pinggang (90 cm)');
      await tester.scrollUntilVisible(
        presetChip,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(presetChip);
      await tester.pumpAndSettle();
      await tester.tap(presetChip);
      await tester.pump();
      expect(find.text('Berat • 90 cm'), findsOneWidget);

      // 2. Tekan Kirim (selalu tampil di sticky bar) tanpa deskripsi -> muncul validasi.
      final submitButton = find.text('Kirim Laporan');
      await tester.tap(submitButton);
      await tester.pump();
      await tester.scrollUntilVisible(
        find.text('Deskripsi kondisi banjir wajib diisi.'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(
        find.text('Deskripsi kondisi banjir wajib diisi.'),
      );
      expect(find.text('Deskripsi kondisi banjir wajib diisi.'), findsOneWidget);

      // 3. Isi deskripsi valid tanpa foto -> muncul error wajib minimal 1 foto.
      await tester.ensureVisible(find.byType(TextFormField));
      await tester.enterText(
        find.byType(TextFormField),
        'Air setinggi pinggang menutup jalan utama.',
      );
      await tester.tap(submitButton);
      await tester.pump();
      expect(
        find.text('Lampirkan minimal 1 foto kondisi banjir.'),
        findsOneWidget,
      );

      // 4. Tambahkan 1 foto ke state lalu kirim laporan.
      final container = ProviderScope.containerOf(
        tester.element(find.byType(CreateReportPage)),
      );
      container.read(createReportProvider.notifier).addPhotoForTest(
        File('non_existent_test_photo.jpg'),
      );
      await tester.pump();

      await tester.tap(submitButton);
      await tester.pumpAndSettle();

      final saved = await mockReportRepository
          .watchReports(const ReportFilter())
          .first;
      expect(saved.length, 1);
      expect(saved.first.waterLevelCm, 90);
      expect(
        saved.first.description,
        'Air setinggi pinggang menutup jalan utama.',
      );
    },
  );
}
