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
import '../../../auth/presentation/auth_providers.dart';
import '../../../settings/presentation/providers/settings_providers.dart';
import '../../data/open_meteo_weather_service.dart';
import '../../domain/flood_report.dart';
import '../providers/map_providers.dart';
import '../widgets/flood_heatmap_layer.dart';
import '../widgets/flood_marker_widget.dart';
import '../widgets/location_search_sheet.dart';
import '../widgets/map_filter_sheet.dart';
import '../widgets/map_legend_bar.dart';
import '../widgets/map_overlays.dart';
import '../widgets/report_detail_bottom_sheet.dart';

/// Halaman utama: Peta sebaran titik banjir real-time berbasis OpenStreetMap.
class MapPage extends ConsumerStatefulWidget {
  const MapPage({
    super.key,
    this.confirmationBuilder,
  });

  final Widget Function(FloodReport report)? confirmationBuilder;

  @override
  ConsumerState<MapPage> createState() => _MapPageState();
}

class _MapPageState extends ConsumerState<MapPage> {
  final MapController _mapController = MapController();
  bool _centeredOnce = false;

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _focusMyLocation() async {
    await ref.read(userLocationProvider.notifier).refresh();
    final locState = ref.read(userLocationProvider);
    locState.when(
      data: (latLng) {
        if (latLng != null) {
          _mapController.move(latLng, 15.0);
        }
      },
      loading: () {},
      error: (err, _) => _showLocationErrorDialog(err),
    );
  }

  void _showLocationErrorDialog(Object err) {
    final failure = mapToAppFailure(err);
    final locService = ref.read(locationServiceProvider);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(failure.message),
        action: failure is LocationServiceDisabledFailure
            ? SnackBarAction(
                label: 'Buka GPS',
                onPressed: () => locService.openLocationSettings(),
              )
            : (failure is PermissionFailure && failure.isPermanentlyDenied)
            ? SnackBarAction(
                label: 'Pengaturan',
                onPressed: () => locService.openAppSettings(),
              )
            : null,
      ),
    );
  }

  Future<void> _openLocationSearch() async {
    final result = await LocationSearchSheet.show(context);
    if (result != null && mounted) {
      _mapController.move(result.location, 14.5);
    }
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
    final filter = ref.watch(reportFilterProvider);
    final reportsAsync = ref.watch(reportsStreamProvider);
    final userLocAsync = ref.watch(userLocationProvider);
    final isDemoMode = ref.watch(isMockBackendProvider);
    final showTiles = ref.watch(enableMapTilesProvider);
    final showHeatmap = ref.watch(showHeatmapProvider);
    final weather = ref.watch(currentWeatherProvider).asData?.value;

    ref.listen<AsyncValue<LatLng?>>(userLocationProvider, (prev, next) {
      final loc = next.asData?.value;
      if (loc != null && !_centeredOnce) {
        _centeredOnce = true;
        _mapController.move(loc, AppConstants.defaultMapZoom);
      }
    });

    final reports = reportsAsync.asData?.value ?? const <FloodReport>[];
    final userLoc = userLocAsync.asData?.value;
    final reportsById = {for (final r in reports) r.id: r};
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

    return Scaffold(
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: userLoc ?? AppConstants.defaultCenter,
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
              if (userLoc != null)
                MarkerLayer(
                  markers: [
                    Marker(
                      point: userLoc,
                      width: 28,
                      height: 28,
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
                  builder: (context, clusterMarkers) =>
                      FloodClusterBadge(count: clusterMarkers.length),
                ),
              ),
              const RichAttributionWidget(
                attributions: [
                  TextSourceAttribution('OpenStreetMap contributors'),
                ],
              ),
            ],
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  MapTopFilterBar(
                    filter: filter,
                    reportCount: reports.length,
                    isDemoMode: isDemoMode,
                    showHeatmap: showHeatmap,
                    weather: weather,
                    onToggleSeverity: ref
                        .read(reportFilterProvider.notifier)
                        .toggleSeverity,
                    onToggleHeatmap: () => ref
                        .read(settingsProvider.notifier)
                        .setShowHeatmap(!showHeatmap),
                    onOpenSearch: _openLocationSearch,
                    onOpenFilterSheet: () => MapFilterSheet.show(context),
                  ),
                  if (reportsAsync.hasError)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: MapErrorBanner(
                        message: mapToAppFailure(reportsAsync.error!).message,
                        onRetry: () => ref.invalidate(reportsStreamProvider),
                      ),
                    ),
                ],
              ),
            ),
          ),
          Positioned(
            right: 16,
            bottom: 92,
            child: Material(
              color: Theme.of(context).colorScheme.surface,
              elevation: 3,
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                onTap: _focusMyLocation,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Theme.of(context).colorScheme.outlineVariant,
                    ),
                  ),
                  child: Center(
                    child: userLocAsync.isLoading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Icon(
                            Icons.my_location_rounded,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: Semantics(
        button: true,
        label: 'Lapor titik banjir baru',
        child: FloatingActionButton.extended(
          heroTag: 'report_flood_fab',
          elevation: 4,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          onPressed: () => context.push('/report'),
          backgroundColor: Theme.of(context).colorScheme.error,
          foregroundColor: Theme.of(context).colorScheme.onError,
          icon: const Icon(Icons.campaign_rounded),
          label: const Text(
            'Lapor Banjir',
            style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: -0.2),
          ),
        ),
      ),
    );
  }
}
