import 'dart:io';

import 'package:firebase_storage/firebase_storage.dart';

import '../../../core/errors/app_failure.dart';
import '../domain/flood_report_repository.dart';

/// Implementasi [MediaStorageRepository] menggunakan Firebase Storage.
class FirebaseStorageMediaRepository implements MediaStorageRepository {
  FirebaseStorageMediaRepository({FirebaseStorage? storage})
      : _storage = storage ?? FirebaseStorage.instance;

  final FirebaseStorage _storage;

  @override
  Future<List<String>> uploadReportPhotos({
    required String reportId,
    required List<File> files,
  }) async {
    try {
      final urls = <String>[];
      for (var i = 0; i < files.length; i++) {
        final ref = _storage.ref('flood_reports/$reportId/photo_$i.jpg');
        await ref.putFile(
          files[i],
          SettableMetadata(contentType: 'image/jpeg'),
        );
        final url = await ref.getDownloadURL();
        urls.add(url);
      }
      return urls;
    } catch (e) {
      throw StorageFailure(
        'Gagal mengunggah foto ke server. Periksa koneksi internet Anda.',
        cause: e,
      );
    }
  }

  @override
  Future<void> deleteReportPhotos(List<String> urls) async {
    for (final url in urls) {
      if (!url.startsWith('http')) continue;
      try {
        await _storage.refFromURL(url).delete();
      } catch (_) {
        // Abaikan jika file sudah terhapus sebelumnya di bucket.
      }
    }
  }
}
