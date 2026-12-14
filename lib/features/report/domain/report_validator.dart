import 'dart:io';

import '../../../core/constants/app_constants.dart';

/// Aturan validasi input form Lapor Banjir.
class ReportValidator {
  const ReportValidator._();

  static String? validateDescription(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Deskripsi kondisi banjir wajib diisi.';
    }
    if (trimmed.length < 10) {
      return 'Deskripsi minimal 10 karakter agar warga lain terbantu.';
    }
    if (trimmed.length > 300) {
      return 'Deskripsi maksimal 300 karakter.';
    }
    return null;
  }

  static String? validateWaterLevel(int cm) {
    if (cm < 1 || cm > AppConstants.maxWaterLevelCm) {
      return 'Ketinggian air harus antara 1–${AppConstants.maxWaterLevelCm} cm.';
    }
    return null;
  }

  static String? validatePhotos(List<File> photos) {
    if (photos.length < AppConstants.minReportPhotos) {
      return 'Lampirkan minimal ${AppConstants.minReportPhotos} foto kondisi banjir.';
    }
    if (photos.length > AppConstants.maxReportPhotos) {
      return 'Maksimal ${AppConstants.maxReportPhotos} foto per laporan.';
    }
    return null;
  }
}
