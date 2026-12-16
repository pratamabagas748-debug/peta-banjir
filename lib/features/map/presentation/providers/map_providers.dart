import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/services/location_service.dart';
import '../../../../core/utils/distance_util.dart';
import '../../../settings/presentation/providers/settings_providers.dart';
import '../../data/map_repository_providers.dart';
import '../../domain/flood_report.dart';
import '../../domain/flood_severity.dart';
import '../../domain/report_filter.dart';

class ReportFilterNotifier extends Notifier<ReportFilter> {
  @override
  ReportFilter build() => const ReportFilter();

  void toggleSeverity(FloodSeverity severity) {
    final next = Set<FloodSeverity>.from(state.severities);
    if (next.contains(severity)) {
      if (next.length == 1) return; // Minimal 1 keparahan tetap dipilih.
      next.remove(severity);
    } else {
      next.add(severity);
    }
    state = state.copyWith(severities: next);
  }

  void setTimeRange(TimeRangeFilter timeRange) {
    state = state.copyWith(timeRange: timeRange);
  }

  void setIncludeReceded(bool include) {
    state = state.copyWith(includeReceded: include);
  }

  void setSortOrder(ReportSortOrder sortOrder) {
    state = state.copyWith(sortOrder: sortOrder);
  }

  void reset() {
    state = const ReportFilter();
  }
}

final reportFilterProvider =
    NotifierProvider<ReportFilterNotifier, ReportFilter>(
      ReportFilterNotifier.new,
    );

/// Dapat di-override ke `false` pada widget test agar tidak meminta tile jaringan.
final enableMapTilesProvider = Provider<bool>((ref) => true);

class _OfflineCacheFlagNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void setUsingCache(bool value) {
    if (state != value) state = value;
  }
}

/// Menunjukkan apakah data laporan yang tampil berasal dari cache offline.
final isUsingOfflineCacheProvider =
    NotifierProvider<_OfflineCacheFlagNotifier, bool>(
      _OfflineCacheFlagNotifier.new,
    );

/// Stream laporan banjir real-time mengikuti filter aktif,
/// dengan fallback ke cache lokal bila koneksi terputus.
final reportsStreamProvider = StreamProvider<List<FloodReport>>((ref) async* {
  final filter = ref.watch(reportFilterProvider);
  final repo = ref.watch(floodReportRepositoryProvider);
  final cache = ref.watch(localReportsCacheProvider);

  try {
    await for (final items in repo.watchReports(filter)) {
      unawaited(
        Future.microtask(
          () => ref
              .read(isUsingOfflineCacheProvider.notifier)
              .setUsingCache(false),
        ),
      );
      yield items;
    }
  } catch (error) {
    final cached = cache?.loadReports() ?? const <FloodReport>[];
    if (cached.isNotEmpty) {
      unawaited(
        Future.microtask(
          () => ref
              .read(isUsingOfflineCacheProvider.notifier)
              .setUsingCache(true),
        ),
      );
      yield cached
          .where((r) => filter.severities.contains(r.severity))
          .toList();
    } else {
      rethrow;
    }
  }
});

/// Shortcut untuk membaca apakah layer heatmap aktif.
final showHeatmapProvider = Provider<bool>(
  (ref) => ref.watch(settingsProvider).showHeatmap,
);

/// Mengelola lokasi GPS pengguna dengan penanganan permission & GPS mati.
class UserLocationNotifier extends AsyncNotifier<LatLng?> {
  @override
  Future<LatLng?> build() async {
    return _fetchSafe();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final service = ref.read(locationServiceProvider);
      return service.getCurrentPosition();
    });
  }

  Future<LatLng?> _fetchSafe() async {
    final service = ref.read(locationServiceProvider);
    return service.getCurrentPosition();
  }
}

final userLocationProvider =
    AsyncNotifierProvider<UserLocationNotifier, LatLng?>(
      UserLocationNotifier.new,
    );

/// Daftar laporan yang sudah diurutkan (Terbaru atau Terdekat dari lokasi).
final sortedReportsProvider = Provider<AsyncValue<List<FloodReport>>>((ref) {
  final reportsAsync = ref.watch(reportsStreamProvider);
  final filter = ref.watch(reportFilterProvider);
  final userLoc =
      ref.watch(userLocationProvider).asData?.value ??
      AppConstants.defaultCenter;

  return reportsAsync.whenData((reports) {
    final copy = List<FloodReport>.from(reports);
    if (filter.sortOrder == ReportSortOrder.nearest) {
      copy.sort((a, b) {
        final distA = DistanceUtil.metersBetween(
          userLoc.latitude,
          userLoc.longitude,
          a.latitude,
          a.longitude,
        );
        final distB = DistanceUtil.metersBetween(
          userLoc.latitude,
          userLoc.longitude,
          b.latitude,
          b.longitude,
        );
        return distA.compareTo(distB);
      });
    } else {
      copy.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    }
    return copy;
  });
});
