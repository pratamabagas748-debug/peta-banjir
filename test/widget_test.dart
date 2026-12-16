import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:peta_banjir/app.dart';
import 'package:peta_banjir/features/auth/presentation/auth_providers.dart';
import 'package:peta_banjir/features/map/presentation/providers/map_providers.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  testWidgets('PetaBanjirApp renders navigation bar', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          isMockBackendProvider.overrideWithValue(true),
          enableMapTilesProvider.overrideWithValue(false),
        ],
        child: const PetaBanjirApp(),
      ),
    );
    await tester.pump();

    expect(find.text('Beranda'), findsOneWidget);
    expect(find.text('Daftar'), findsOneWidget);
    expect(find.text('Riwayat'), findsOneWidget);
    expect(find.text('Pengaturan'), findsOneWidget);
  });
}
