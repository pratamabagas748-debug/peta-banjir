import 'dart:io';

import 'flood_report.dart';
import 'report_filter.dart';

class CreateReportParams {
  const CreateReportParams({
    required this.userId,
    required this.latitude,
    required this.longitude,
    required this.waterLevelCm,
    required this.description,
    required this.photoFiles,
  });

  final String userId;
  final double latitude;
  final double longitude;
  final int waterLevelCm;
  final String description;
  final List<File> photoFiles;
}

/// Kontrak penyimpanan media (Firebase Storage / Supabase Storage).
abstract class MediaStorageRepository {
  Future<List<String>> uploadReportPhotos({
    required String reportId,
    required List<File> files,
  });

  Future<void> deleteReportPhotos(List<String> urls);
}

/// Kontrak repository laporan banjir (Firestore / Supabase / Mock).
abstract class FloodReportRepository {
  Stream<List<FloodReport>> watchReports(ReportFilter filter);

  Stream<List<FloodReport>> watchUserReports(String userId);

  Future<FloodReport> createReport(CreateReportParams params);

  Future<void> confirmReport({
    required String reportId,
    required String userId,
    required ConfirmationType type,
  });

  Future<ConfirmationType?> getUserConfirmation({
    required String reportId,
    required String userId,
  });

  Future<void> updateReportStatus({
    required String reportId,
    required ReportStatus status,
  });

  Future<void> updateReportDetails({
    required String reportId,
    required int waterLevelCm,
    required String description,
  });

  Future<void> deleteReport({required String reportId});
}
