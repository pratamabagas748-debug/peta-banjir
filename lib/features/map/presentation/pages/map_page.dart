import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_marker_cluster/flutter_map_marker_cluster.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../core/services/location_service.dart';
import '../../../../core/utils/distance_util.dart';
import '../../../auth/presentation/auth_providers.dart';
import '../../../settings/presentation/providers/settings_providers.dart';
import '../../data/nominatim_search_service.dart';
import '../../data/open_meteo_weather_service.dart';
import '../../domain/flood_report.dart';
import '../../domain/flood_severity.dart';
import '../providers/map_providers.dart';
import '../widgets/flood_heatmap_layer.dart';
import '../widgets/flood_marker_widget.dart';
import '../widgets/home_dashboard_panel.dart';
import '../widgets/location_search_sheet.dart';
import '../widgets/map_filter_sheet.dart';
import '../widgets/map_header_bar.dart';
import '../widgets/map_overlays.dart';
import '../widgets/report_detail_bottom_sheet.dart';

/// Beranda utama PetaBanjir: peta interaktif + ringkasan kondisi di sekitar.
class MapPage extends ConsumerStatefulWidget {
  const MapPage({super.key, this.confirmationBuilder});

  final Widget Function(FloodReport report)? confirmationBuilder;

  @override
  ConsumerState<MapPage> createState() => _MapPageState();
}

class _MapPageState extends ConsumerState<MapPage> {
  final MapController _mapController = MapController();
  bool _centeredOnce = false;
  bool _isDashboardCollapsed = false;

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _focusMyLocation() async {
    await ref.read(userLocationProvider.notifier).refresh();
    final state = ref.read(userLocationProvider);
    state.when(
      data: (point) {
        if (point != null) _mapController.move(point, 16);
      },
      loading: () {},
      error: (error, _) => _showLocationError(error),
    );
  }

  void _showLocationError(Object error) {
    final failure = mapToAppFailure(error);
    final service = ref.read(locationServiceProvider);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(failure.message),
        action: failure is LocationServiceDisabledFailure
            ? SnackBarAction(
                label: 'Aktifkan GPS',
                onPressed: service.openLocationSettings,
              )
            : failure is PermissionFailure && failure.isPermanentlyDenied
            ? SnackBarAction(
                label: 'Pengaturan',
                onPressed: service.openAppSettings,
              )
            : null,
      ),
    );
  }

  Future<void> _openSearch() async {
    final result = await LocationSearchSheet.show(context);
    if (result != null && mounted) _mapController.move(result.location, 15);
  }

  void _openDetail(FloodReport report) {
    ReportDetailBottomSheet.show(
      context,
      report,
      confirmationSection: widget.confirmationBuilder?.call(report),
    );
  }

  @override
  Widget build(BuildContext context) {
    final reportsAsync = ref.watch(reportsStreamProvider);
    final locationAsync = ref.watch(userLocationProvider);
    final isDemo = ref.watch(isMockBackendProvider);
    final showTiles = ref.watch(enableMapTilesProvider);
    final showHeatmap = ref.watch(showHeatmapProvider);
    final isOfflineCache = ref.watch(isUsingOfflineCacheProvider);
    final weather = ref.watch(currentWeatherProvider).asData?.value;
    final reports = reportsAsync.asData?.value ?? const <FloodReport>[];
    final location = locationAsync.asData?.value;
    final mapCenter = location ?? AppConstants.defaultCenter;
    final areaKey = NominatimSearchService.cacheKey(mapCenter);
    final areaAsync = ref.watch(areaNameProvider(areaKey));

    ref.listen<AsyncValue<LatLng?>>(userLocationProvider, (previous, next) {
      final point = next.asData?.value;
      if (point != null && !_centeredOnce) {
        _centeredOnce = true;
        _mapController.move(point, AppConstants.defaultMapZoom);
      }
    });

    final active = reports.where((r) => r.isActiveAt()).toList();
    final heavy = active.where((r) => r.severity == FloodSeverity.heavy).length;
    final moderate = active
        .where((r) => r.severity == FloodSeverity.moderate)
        .length;
    final light = active.where((r) => r.severity == FloodSeverity.light).length;
    final nearest = location == null || active.isEmpty
        ? null
        : active.reduce(
            (a, b) =>
                DistanceUtil.metersBetween(
                      location.latitude,
                      location.longitude,
                      a.latitude,
                      a.longitude,
                    ) <=
                    DistanceUtil.metersBetween(
                      location.latitude,
                      location.longitude,
                      b.latitude,
                      b.longitude,
                    )
                ? a
                : b,
          );
    final highest = active.isEmpty
        ? null
        : active.reduce((a, b) => a.waterLevelCm >= b.waterLevelCm ? a : b);
    final markers = reports
        .map(
          (report) => Marker(
            key: ValueKey(report.id),
            point: LatLng(report.latitude, report.longitude),
            width: 52,
            height: 56,
            child: FloodMarkerWidget(report: report),
          ),
        )
        .toList();
    final reportsById = {for (final report in reports) report.id: report};

    return Scaffold(
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: mapCenter,
              initialZoom: AppConstants.defaultMapZoom,
              minZoom: 4,
              maxZoom: 18,
            ),
            children: [
              if (showTiles)
                TileLayer(
                  urlTemplate: AppConstants.osmTileUrl,
                  userAgentPackageName: AppConfig.osmUserAgentPackage,
                ),
              if (showHeatmap && reports.isNotEmpty)
                FloodHeatmapLayer(reports: reports),
              if (location != null)
                MarkerLayer(
                  markers: [
                    Marker(
                      point: location,
                      width: 30,
                      height: 30,
                      child: const UserLocationDot(),
                    ),
                  ],
                ),
              MarkerClusterLayerWidget(
                options: MarkerClusterLayerOptions(
                  maxClusterRadius: 48,
                  size: const Size(48, 48),
                  markers: markers,
                  centerMarkerOnClick: false,
                  onMarkerTap: (marker) {
                    final key = marker.key;
                    if (key is ValueKey<String>) {
                      final report = reportsById[key.value];
                      if (report != null) _openDetail(report);
                    }
                  },
                  builder: (context, cluster) =>
                      FloodClusterBadge(count: cluster.length),
                ),
              ),
              const RichAttributionWidget(
                attributions: [
                  TextSourceAttribution('OpenStreetMap contributors'),
                ],
              ),
            ],
          ),
          const MapHeaderGradient(),
          SafeArea(
            child: Column(
              children: [
                MapHeaderBar(
                  location: location,
                  mapCenter: mapCenter,
                  areaAsync: areaAsync,
                  isDemo: isDemo,
                  onOpenSearch: _openSearch,
                  onOpenSettings: () => context.go('/settings'),
                  onOpenFilter: () => MapFilterSheet.show(context),
                ),
                if (isOfflineCache)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: MapErrorBanner(
                      message:
                          'Mode offline: menampilkan laporan terakhir yang tersimpan.',
                      onRetry: () => ref.invalidate(reportsStreamProvider),
                    ),
                  )
                else if (reportsAsync.hasError && _isDashboardCollapsed)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: MapErrorBanner(
                      message: mapToAppFailure(reportsAsync.error!).message,
                      onRetry: () => ref.invalidate(reportsStreamProvider),
                    ),
                  ),
                const Spacer(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      MapActionPill(
                        icon: Icons.my_location_rounded,
                        label: 'Lokasi saya',
                        onTap: _focusMyLocation,
                      ),
                      const SizedBox(width: 8),
                      MapActionPill(
                        icon: showHeatmap
                            ? Icons.layers_rounded
                            : Icons.layers_outlined,
                        label: showHeatmap ? 'Heatmap aktif' : 'Heatmap',
                        onTap: () => ref
                            .read(settingsProvider.notifier)
                            .setShowHeatmap(!showHeatmap),
                      ),
                    ],
                  ),
                ),
                HomeDashboardPanel(
                  activeCount: active.length,
                  heavy: heavy,
                  moderate: moderate,
                  light: light,
                  nearest: nearest,
                  highest: highest,
                  weather: weather,
                  reportsLoading: reportsAsync.isLoading,
                  hasError: reportsAsync.hasError,
                  isCollapsed: _isDashboardCollapsed,
                  onToggleCollapsed: () => setState(
                    () => _isDashboardCollapsed = !_isDashboardCollapsed,
                  ),
                  onRetry: () => ref.invalidate(reportsStreamProvider),
                  onOpenList: () => context.go('/list'),
                  onCreateReport: () => context.push('/report'),
                  onOpenHighest:
                      highest == null ? null : () => _openDetail(highest),
                  onOpenNearest:
                      nearest == null ? null : () => _openDetail(nearest),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
