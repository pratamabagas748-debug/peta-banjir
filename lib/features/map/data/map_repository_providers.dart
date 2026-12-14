import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/services/preferences_provider.dart';
import '../../auth/presentation/auth_providers.dart';
import '../domain/flood_report_repository.dart';
import 'firebase_storage_media_repository.dart';
import 'firestore_flood_report_repository.dart';
import 'inline_base64_media_repository.dart';
import 'local_reports_cache.dart';
import 'mock_flood_report_repository.dart';

final localReportsCacheProvider = Provider<LocalReportsCache?>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  if (prefs == null) return null;
  return LocalReportsCache(prefs);
});

final mediaStorageRepositoryProvider = Provider<MediaStorageRepository>((ref) {
  if (AppConfig.useFirebaseStorage) {
    return FirebaseStorageMediaRepository();
  }
  return InlineBase64MediaRepository();
});

final floodReportRepositoryProvider = Provider<FloodReportRepository>((ref) {
  final isMock = ref.watch(isMockBackendProvider);
  if (isMock) {
    return MockFloodReportRepository();
  }
  return FirestoreFloodReportRepository(
    firestore: FirebaseFirestore.instance,
    mediaRepository: ref.watch(mediaStorageRepositoryProvider),
    localCache: ref.watch(localReportsCacheProvider),
  );
});
