import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/utils/geohash_util.dart';
import '../domain/flood_report.dart';
import '../domain/flood_report_repository.dart';
import '../domain/flood_severity.dart';
import '../domain/report_filter.dart';
import 'flood_report_dto.dart';
import 'local_reports_cache.dart';

/// Implementasi [FloodReportRepository] berbasis Cloud Firestore.
class FirestoreFloodReportRepository implements FloodReportRepository {
  FirestoreFloodReportRepository({
    required FirebaseFirestore firestore,
    required MediaStorageRepository mediaRepository,
    LocalReportsCache? localCache,
  })  : _firestore = firestore,
        _mediaRepository = mediaRepository,
        _localCache = localCache;

  final FirebaseFirestore _firestore;
  final MediaStorageRepository _mediaRepository;
  final LocalReportsCache? _localCache;
  final Uuid _uuid = const Uuid();

  CollectionReference<Map<String, dynamic>> get _reportsRef =>
      _firestore.collection(AppConstants.reportsCollection);

  @override
  Stream<List<FloodReport>> watchReports(ReportFilter filter) {
    final cutoff = DateTime.now().toUtc().subtract(filter.timeRange.duration);
    final query = _reportsRef
        .where(
          'lastConfirmedAt',
          isGreaterThanOrEqualTo: Timestamp.fromDate(cutoff),
        )
        .orderBy('lastConfirmedAt', descending: true)
        .limit(200);

    return query.snapshots().map((snapshot) {
      final all = snapshot.docs.map(FloodReportDto.fromFirestore).toList();
      if (_localCache != null && all.isNotEmpty) {
        unawaited(_localCache.saveReports(all));
      }
      return _applyClientFilter(all, filter);
    }).handleError((Object error, StackTrace stackTrace) {
      throw mapToAppFailure(error);
    });
  }

  @override
  Stream<List<FloodReport>> watchUserReports(String userId) {
    return _reportsRef
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(FloodReportDto.fromFirestore).toList())
        .handleError((Object error, StackTrace stackTrace) {
      throw mapToAppFailure(error);
    });
  }

  @override
  Future<FloodReport> createReport(CreateReportParams params) async {
    try {
      final reportId = _uuid.v4();
      final now = DateTime.now().toUtc();
      final photoUrls = params.photoFiles.isEmpty
          ? const <String>[]
          : await _mediaRepository.uploadReportPhotos(
              reportId: reportId,
              files: params.photoFiles,
            );

      final report = FloodReport(
        id: reportId,
        userId: params.userId,
        latitude: params.latitude,
        longitude: params.longitude,
        geohash: GeohashUtil.encode(params.latitude, params.longitude),
        waterLevelCm: params.waterLevelCm,
        severity: FloodSeverity.fromWaterLevel(params.waterLevelCm),
        description: params.description.trim(),
        photoUrls: photoUrls,
        status: ReportStatus.active,
        confirmCount: 1,
        recedeCount: 0,
        createdAt: now,
        updatedAt: now,
        lastConfirmedAt: now,
      );

      await _reportsRef
          .doc(reportId)
          .set(FloodReportDto.toFirestoreCreate(report));
      return report;
    } catch (e) {
      throw mapToAppFailure(e);
    }
  }

  @override
  Future<void> confirmReport({
    required String reportId,
    required String userId,
    required ConfirmationType type,
  }) async {
    try {
      final reportRef = _reportsRef.doc(reportId);
      final confirmationRef = reportRef
          .collection(AppConstants.confirmationsSubcollection)
          .doc(userId);

      await _firestore.runTransaction((tx) async {
        final existingConfirm = await tx.get(confirmationRef);
        if (existingConfirm.exists) {
          throw const ValidationFailure(
            'Anda sudah memberikan konfirmasi pada laporan ini.',
          );
        }

        final reportSnap = await tx.get(reportRef);
        if (!reportSnap.exists) {
          throw const ValidationFailure('Laporan banjir sudah tidak tersedia.');
        }

        final data = reportSnap.data() ?? <String, dynamic>{};
        final currentConfirm = (data['confirmCount'] as num?)?.toInt() ?? 0;
        final currentRecede = (data['recedeCount'] as num?)?.toInt() ?? 0;
        final now = Timestamp.now();

        tx.set(confirmationRef, {
          'userId': userId,
          'type': type.value,
          'createdAt': now,
        });

        if (type == ConfirmationType.stillFlooded) {
          tx.update(reportRef, {
            'confirmCount': currentConfirm + 1,
            'lastConfirmedAt': now,
            'updatedAt': now,
          });
        } else {
          final nextRecede = currentRecede + 1;
          final shouldMarkReceded =
              nextRecede >= AppConstants.autoRecedeThreshold &&
              nextRecede > currentConfirm;

          tx.update(reportRef, {
            'recedeCount': nextRecede,
            'updatedAt': now,
            if (shouldMarkReceded) 'status': ReportStatus.receded.value,
          });
        }
      });
    } catch (e) {
      throw mapToAppFailure(e);
    }
  }

  @override
  Future<ConfirmationType?> getUserConfirmation({
    required String reportId,
    required String userId,
  }) async {
    try {
      final doc = await _reportsRef
          .doc(reportId)
          .collection(AppConstants.confirmationsSubcollection)
          .doc(userId)
          .get();
      if (!doc.exists) return null;
      return ConfirmationType.fromString(doc.data()?['type'] as String?);
    } catch (e) {
      throw mapToAppFailure(e);
    }
  }

  @override
  Future<void> updateReportStatus({
    required String reportId,
    required ReportStatus status,
  }) async {
    try {
      final now = Timestamp.now();
      await _reportsRef.doc(reportId).update({
        'status': status.value,
        'updatedAt': now,
        if (status == ReportStatus.active) 'lastConfirmedAt': now,
      });
    } catch (e) {
      throw mapToAppFailure(e);
    }
  }

  @override
  Future<void> updateReportDetails({
    required String reportId,
    required int waterLevelCm,
    required String description,
  }) async {
    try {
      final now = Timestamp.now();
      await _reportsRef.doc(reportId).update({
        'waterLevelCm': waterLevelCm,
        'severity': FloodSeverity.fromWaterLevel(waterLevelCm).value,
        'description': description.trim(),
        'updatedAt': now,
        'lastConfirmedAt': now,
      });
    } catch (e) {
      throw mapToAppFailure(e);
    }
  }

  @override
  Future<void> deleteReport({required String reportId}) async {
    try {
      final reportRef = _reportsRef.doc(reportId);
      final snap = await reportRef.get();
      final data = snap.data();

      final confirmations = await reportRef
          .collection(AppConstants.confirmationsSubcollection)
          .get();
      final batch = _firestore.batch();
      for (final doc in confirmations.docs) {
        batch.delete(doc.reference);
      }
      batch.delete(reportRef);
      await batch.commit();

      final photoUrls = (data?['photoUrls'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList();
      if (photoUrls.isNotEmpty) {
        await _mediaRepository.deleteReportPhotos(photoUrls);
      }
    } catch (e) {
      throw mapToAppFailure(e);
    }
  }

  List<FloodReport> _applyClientFilter(
    List<FloodReport> items,
    ReportFilter filter,
  ) {
    final now = DateTime.now();
    return items.where((report) {
      if (!filter.severities.contains(report.severity)) return false;
      if (!filter.includeReceded && !report.isActiveAt(now: now)) {
        return false;
      }
      return true;
    }).toList();
  }
}
