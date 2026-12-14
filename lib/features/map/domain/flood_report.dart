import 'package:flutter/foundation.dart';

import '../../../core/constants/app_constants.dart';
import 'flood_severity.dart';

enum ReportStatus {
  active,
  receded;

  static ReportStatus fromString(String? value) {
    return value == 'receded' ? ReportStatus.receded : ReportStatus.active;
  }

  String get value => name;

  String get label => switch (this) {
    ReportStatus.active => 'Masih Banjir',
    ReportStatus.receded => 'Surut / Selesai',
  };
}

enum ConfirmationType {
  stillFlooded('still_flooded', 'Masih banjir'),
  receded('receded', 'Sudah surut');

  const ConfirmationType(this.value, this.label);

  final String value;
  final String label;

  static ConfirmationType fromString(String? raw) {
    return raw == 'receded'
        ? ConfirmationType.receded
        : ConfirmationType.stillFlooded;
  }
}

class ReportConfirmation {
  const ReportConfirmation({
    required this.userId,
    required this.type,
    required this.createdAt,
  });

  final String userId;
  final ConfirmationType type;
  final DateTime createdAt;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ReportConfirmation &&
        other.userId == userId &&
        other.type == type &&
        other.createdAt == createdAt;
  }

  @override
  int get hashCode => Object.hash(userId, type, createdAt);
}

/// Entity immutable laporan banjir pada layer domain.
class FloodReport {
  const FloodReport({
    required this.id,
    required this.userId,
    required this.latitude,
    required this.longitude,
    required this.geohash,
    required this.waterLevelCm,
    required this.severity,
    required this.description,
    required this.photoUrls,
    required this.status,
    required this.confirmCount,
    required this.recedeCount,
    required this.createdAt,
    required this.updatedAt,
    DateTime? lastConfirmedAt,
  }) : lastConfirmedAt = lastConfirmedAt ?? createdAt;

  final String id;
  final String userId;
  final double latitude;
  final double longitude;
  final String geohash;
  final int waterLevelCm;
  final FloodSeverity severity;
  final String description;
  final List<String> photoUrls;
  final ReportStatus status;
  final int confirmCount;
  final int recedeCount;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime lastConfirmedAt;

  /// Laporan otomatis dianggap kedaluwarsa/surut setelah 24 jam tanpa konfirmasi.
  bool isExpired({DateTime? now}) {
    final reference = now ?? DateTime.now();
    return reference.difference(lastConfirmedAt) >=
        AppConstants.reportAutoExpireDuration;
  }

  /// Status efektif di UI dengan memperhitungkan kedaluwarsa otomatis 24 jam.
  ReportStatus effectiveStatus({DateTime? now}) {
    if (status == ReportStatus.receded || isExpired(now: now)) {
      return ReportStatus.receded;
    }
    return ReportStatus.active;
  }

  bool isActiveAt({DateTime? now}) =>
      effectiveStatus(now: now) == ReportStatus.active;

  FloodReport copyWith({
    String? id,
    String? userId,
    double? latitude,
    double? longitude,
    String? geohash,
    int? waterLevelCm,
    FloodSeverity? severity,
    String? description,
    List<String>? photoUrls,
    ReportStatus? status,
    int? confirmCount,
    int? recedeCount,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? lastConfirmedAt,
  }) {
    return FloodReport(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      geohash: geohash ?? this.geohash,
      waterLevelCm: waterLevelCm ?? this.waterLevelCm,
      severity: severity ?? this.severity,
      description: description ?? this.description,
      photoUrls: photoUrls ?? this.photoUrls,
      status: status ?? this.status,
      confirmCount: confirmCount ?? this.confirmCount,
      recedeCount: recedeCount ?? this.recedeCount,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      lastConfirmedAt: lastConfirmedAt ?? this.lastConfirmedAt,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is FloodReport &&
        other.id == id &&
        other.userId == userId &&
        other.latitude == latitude &&
        other.longitude == longitude &&
        other.geohash == geohash &&
        other.waterLevelCm == waterLevelCm &&
        other.severity == severity &&
        other.description == description &&
        listEquals(other.photoUrls, photoUrls) &&
        other.status == status &&
        other.confirmCount == confirmCount &&
        other.recedeCount == recedeCount &&
        other.createdAt == createdAt &&
        other.updatedAt == updatedAt &&
        other.lastConfirmedAt == lastConfirmedAt;
  }

  @override
  int get hashCode => Object.hash(
    id,
    userId,
    latitude,
    longitude,
    geohash,
    waterLevelCm,
    severity,
    description,
    Object.hashAll(photoUrls),
    status,
    confirmCount,
    recedeCount,
    createdAt,
    updatedAt,
    lastConfirmedAt,
  );
}
