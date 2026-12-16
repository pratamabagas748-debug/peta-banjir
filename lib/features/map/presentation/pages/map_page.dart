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
import '../../../../core/theme/app_colors.dart';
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
import '../widgets/location_search_sheet.dart';
import '../widgets/map_filter_sheet.dart';
import '../widgets/map_overlays.dart';
import '../widgets/report_detail_bottom_sheet.dart';

final _areaNameProvider = FutureProvider.family<String?, String>((ref, key) async {
  final parts = key.split(',');
  if (parts.length != 2) return null;
  final point = LatLng(double.parse(parts[0]), double.parse(parts[1]));
  return ref.read(nominatimSearchServiceProvider).reverse(point);
});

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
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(failure.message),
      action: failure is LocationServiceDisabledFailure
          ? SnackBarAction(label: 'Aktifkan GPS', onPressed: service.openLocationSettings)
          : failure is PermissionFailure && failure.isPermanentlyDenied
              ? SnackBarAction(label: 'Pengaturan', onPressed: service.openAppSettings)
              : null,
    ));
  }

  Future<void> _openSearch() async {
    final result = await LocationSearchSheet.show(context);
    if (result != null && mounted) _mapController.move(result.location, 15);
  }

  void _openDetail(FloodReport report) => ReportDetailBottomSheet.show(
    context, report, confirmationSection: widget.confirmationBuilder?.call(report),
  );

  @override
  Widget build(BuildContext context) {
    final reportsAsync = ref.watch(reportsStreamProvider);
    final locationAsync = ref.watch(userLocationProvider);
    final isDemo = ref.watch(isMockBackendProvider);
    final showTiles = ref.watch(enableMapTilesProvider);
    final showHeatmap = ref.watch(showHeatmapProvider);
    final weather = ref.watch(currentWeatherProvider).asData?.value;
    final reports = reportsAsync.asData?.value ?? const <FloodReport>[];
    final location = locationAsync.asData?.value;
    final mapCenter = location ?? AppConstants.defaultCenter;
    final areaAsync = ref.watch(_areaNameProvider('${mapCenter.latitude},${mapCenter.longitude}'));

    ref.listen<AsyncValue<LatLng?>>(userLocationProvider, (previous, next) {
      final point = next.asData?.value;
      if (point != null && !_centeredOnce) {
        _centeredOnce = true;
        _mapController.move(point, AppConstants.defaultMapZoom);
      }
    });

    final active = reports.where((r) => r.isActiveAt()).toList();
    final heavy = active.where((r) => r.severity == FloodSeverity.heavy).length;
    final moderate = active.where((r) => r.severity == FloodSeverity.moderate).length;
    final light = active.where((r) => r.severity == FloodSeverity.light).length;
    final nearest = location == null || active.isEmpty ? null : (List<FloodReport>.from(active)
      ..sort((a, b) => DistanceUtil.metersBetween(location.latitude, location.longitude, a.latitude, a.longitude)
          .compareTo(DistanceUtil.metersBetween(location.latitude, location.longitude, b.latitude, b.longitude)))).first;
    final highest = active.isEmpty ? null : (List<FloodReport>.from(active)
      ..sort((a, b) => b.waterLevelCm.compareTo(a.waterLevelCm))).first;
    final markers = reports.map((report) => Marker(
      key: ValueKey(report.id),
      point: LatLng(report.latitude, report.longitude),
      width: 52,
      height: 56,
      child: FloodMarkerWidget(report: report),
    )).toList();
    final reportsById = {for (final report in reports) report.id: report};

    return Scaffold(
      body: Stack(children: [
        FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            initialCenter: mapCenter,
            initialZoom: AppConstants.defaultMapZoom,
            minZoom: 4,
            maxZoom: 18,
          ),
          children: [
            if (showTiles) TileLayer(
              urlTemplate: AppConstants.osmTileUrl,
              userAgentPackageName: AppConfig.osmUserAgentPackage,
            ),
            if (showHeatmap && reports.isNotEmpty) FloodHeatmapLayer(reports: reports),
            if (location != null) MarkerLayer(markers: [Marker(
              point: location, width: 30, height: 30, child: const UserLocationDot(),
            )]),
            MarkerClusterLayerWidget(options: MarkerClusterLayerOptions(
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
              builder: (context, cluster) => FloodClusterBadge(count: cluster.length),
            )),
            const RichAttributionWidget(attributions: [TextSourceAttribution('OpenStreetMap contributors')]),
          ],
        ),
        // Lapisan gradasi menjaga teks tetap terbaca di atas peta.
        Positioned(top: 0, left: 0, right: 0, height: 210,
          child: IgnorePointer(child: DecoratedBox(decoration: BoxDecoration(
            gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
              colors: [const Color(0xFF062B49).withValues(alpha: .88), const Color(0xFF062B49).withValues(alpha: .35), Colors.transparent]),
          )))),
        SafeArea(child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 10, 18, 8),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Container(width: 42, height: 42, decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .16), borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.white.withValues(alpha: .22)),
                ), child: const Icon(Icons.water_drop_rounded, color: Colors.white, size: 24)),
                const SizedBox(width: 11),
                const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('PETA BANJIR', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900, letterSpacing: 1.1)),
                  Text('Pantau kondisi • Tetap siaga', style: TextStyle(color: Color(0xFFD7F0FF), fontSize: 11.5, fontWeight: FontWeight.w500)),
                ])),
                _GlassIconButton(icon: Icons.notifications_none_rounded, onTap: () => context.push('/settings')),
                const SizedBox(width: 8),
                _GlassIconButton(icon: Icons.tune_rounded, onTap: () => MapFilterSheet.show(context)),
              ]),
              const SizedBox(height: 14),
              Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(17),
                elevation: 8,
                shadowColor: Colors.black.withValues(alpha: .16),
                child: InkWell(
                  borderRadius: BorderRadius.circular(17), onTap: _openSearch,
                  child: Padding(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13), child: Row(children: [
                    const Icon(Icons.search_rounded, color: Color(0xFF087E8B), size: 23),
                    const SizedBox(width: 10),
                    const Expanded(child: Text('Cari wilayah atau alamat...', style: TextStyle(color: Color(0xFF64748B), fontSize: 13, fontWeight: FontWeight.w500))),
                    Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                      decoration: BoxDecoration(color: const Color(0xFFE6F5F6), borderRadius: BorderRadius.circular(9)),
                      child: const Text('CARI', style: TextStyle(color: Color(0xFF087E8B), fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: .5)),
                    ),
                  ])),
                ),
              ),
              const SizedBox(height: 9),
              Row(children: [
                const Icon(Icons.location_on_rounded, color: Color(0xFFB8F2F0), size: 15),
                const SizedBox(width: 5),
                Expanded(child: Text(
                  location == null ? 'Lokasi peta • ${mapCenter.latitude.toStringAsFixed(4)}, ${mapCenter.longitude.toStringAsFixed(4)}' : areaAsync.when(
                    data: (name) => name?.isNotEmpty == true ? name! : 'Lokasi Anda • ${location.latitude.toStringAsFixed(4)}, ${location.longitude.toStringAsFixed(4)}',
                    loading: () => 'Mencari detail lokasi Anda...',
                    error: (_, __) => 'Lokasi Anda • ${location.latitude.toStringAsFixed(4)}, ${location.longitude.toStringAsFixed(4)}',
                  ),
                  maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w600),
                )),
                if (isDemo) Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(color: const Color(0xFFFFE7B0), borderRadius: BorderRadius.circular(20)),
                  child: const Text('MODE DEMO', style: TextStyle(color: Color(0xFF7C4200), fontSize: 9, fontWeight: FontWeight.w900))),
              ]),
            ]),
          ),
          const Spacer(),
          Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 12), child: Row(mainAxisAlignment: MainAxisAlignment.end, children: [
            _MapActionButton(icon: Icons.my_location_rounded, label: 'Lokasi saya', onTap: _focusMyLocation),
            const SizedBox(width: 8),
            _MapActionButton(icon: showHeatmap ? Icons.layers_rounded : Icons.layers_outlined,
              label: showHeatmap ? 'Heatmap aktif' : 'Heatmap', onTap: () => ref.read(settingsProvider.notifier).setShowHeatmap(!showHeatmap)),
          ])),
          _HomeDashboardPanel(
            activeCount: active.length, heavy: heavy, moderate: moderate, light: light,
            nearest: nearest, highest: highest, weather: weather,
            reportsLoading: reportsAsync.isLoading,
            hasError: reportsAsync.hasError,
            onRetry: () => ref.invalidate(reportsStreamProvider),
            onOpenList: () => context.go('/list'),
            onCreateReport: () => context.push('/report'),
            onOpenDetail: nearest == null ? null : () => _openDetail(nearest),
          ),
        ])),
      ]),
    );
  }
}

class _HomeDashboardPanel extends StatelessWidget {
  const _HomeDashboardPanel({required this.activeCount, required this.heavy, required this.moderate,
    required this.light, required this.nearest, required this.highest, required this.weather,
    required this.reportsLoading, required this.hasError, required this.onRetry,
    required this.onOpenList, required this.onCreateReport, required this.onOpenDetail});
  final int activeCount, heavy, moderate, light;
  final FloodReport? nearest, highest;
  final WeatherSnapshot? weather;
  final bool reportsLoading, hasError;
  final VoidCallback onRetry, onOpenList, onCreateReport;
  final VoidCallback? onOpenDetail;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final ink = isDark ? Colors.white : const Color(0xFF102A43);
    final muted = isDark ? const Color(0xFFB7C6D5) : const Color(0xFF64748B);
    return Container(
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .49),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF101D2B) : const Color(0xFFF7FAFC),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .22), blurRadius: 28, offset: const Offset(0, -8))],
      ),
      child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(18, 11, 18, 18), child: Column(
        crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Center(child: Container(width: 38, height: 4, decoration: BoxDecoration(color: muted.withValues(alpha: .35), borderRadius: BorderRadius.circular(8)))),
          const SizedBox(height: 15),
          Row(children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Ringkasan kondisi', style: TextStyle(color: ink, fontSize: 18, fontWeight: FontWeight.w900, letterSpacing: -.45)),
              const SizedBox(height: 3), Text('Informasi laporan banjir yang masih aktif', style: TextStyle(color: muted, fontSize: 11.5)),
            ])),
            Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(color: const Color(0xFFE0F2FE), borderRadius: BorderRadius.circular(11)),
              child: const Row(children: [Icon(Icons.sensors_rounded, size: 14, color: Color(0xFF0369A1)), SizedBox(width: 5),
                Text('PANTAUAN', style: TextStyle(color: Color(0xFF075985), fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: .5))]),
            ),
          ]),
          const SizedBox(height: 14),
          Container(padding: const EdgeInsets.all(15), decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFF075985), Color(0xFF087E8B), Color(0xFF0D9488)], begin: Alignment.topLeft, end: Alignment.bottomRight),
            borderRadius: BorderRadius.circular(20),
          ), child: Row(children: [
            Container(width: 48, height: 48, decoration: BoxDecoration(color: Colors.white.withValues(alpha: .15), borderRadius: BorderRadius.circular(15)),
              child: const Icon(Icons.water_damage_rounded, color: Colors.white, size: 27)),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Titik banjir aktif', style: TextStyle(color: Color(0xFFD7F5F4), fontSize: 11, fontWeight: FontWeight.w600)),
              const SizedBox(height: 1),
              Text(reportsLoading ? '...' : '$activeCount titik', style: const TextStyle(color: Colors.white, fontSize: 25, height: 1.1, fontWeight: FontWeight.w900)),
            ])),
            Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
              decoration: BoxDecoration(color: Colors.white.withValues(alpha: .15), borderRadius: BorderRadius.circular(11)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                const Text('CUACA', style: TextStyle(color: Color(0xFFD7F5F4), fontSize: 8, fontWeight: FontWeight.w800, letterSpacing: .8)),
                const SizedBox(height: 2), Row(children: [Icon(_weatherIcon(weather), color: Colors.white, size: 15), const SizedBox(width: 4),
                  Text(weather?.label ?? 'Memuat', style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800))]),
              ]),
            ),
          ])),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: _SeverityTile(label: 'BERAT', count: heavy, color: AppColors.severityHeavy, background: const Color(0xFFFEE2E2), icon: Icons.warning_rounded)),
            const SizedBox(width: 8),
            Expanded(child: _SeverityTile(label: 'SEDANG', count: moderate, color: AppColors.severityModerate, background: const Color(0xFFFFEDD5), icon: Icons.error_outline_rounded)),
            const SizedBox(width: 8),
            Expanded(child: _SeverityTile(label: 'RINGAN', count: light, color: AppColors.severityLightText, background: const Color(0xFFFEF3C7), icon: Icons.info_outline_rounded)),
          ]),
          const SizedBox(height: 15),
          Row(children: [Text('Detail titik terpantau', style: TextStyle(color: ink, fontSize: 14, fontWeight: FontWeight.w900)),
            const Spacer(), InkWell(onTap: onOpenList, child: const Text('Lihat semua  ›', style: TextStyle(color: Color(0xFF087E8B), fontSize: 11, fontWeight: FontWeight.w800))) ]),
          const SizedBox(height: 9),
          if (hasError) _InfoMessage(icon: Icons.wifi_off_rounded, title: 'Data belum dapat dimuat', subtitle: 'Periksa koneksi lalu coba lagi.', action: 'Coba lagi', onTap: onRetry)
          else if (highest != null) _ReportHighlightCard(report: highest!, label: 'POTENSI TERTINGGI', icon: Icons.trending_up_rounded, onTap: onOpenList)
          else _InfoMessage(icon: Icons.verified_rounded, title: reportsLoading ? 'Memuat laporan banjir...' : 'Belum ada laporan banjir aktif',
            subtitle: reportsLoading ? 'Sedang mengambil data terbaru.' : 'Bagikan kondisi di sekitar agar warga lain tetap waspada.', action: reportsLoading ? null : 'Buat laporan', onTap: reportsLoading ? null : onCreateReport),
          if (nearest != null && nearest!.id != highest?.id) ...[
            const SizedBox(height: 8), _ReportHighlightCard(report: nearest!, label: 'TITIK TERDEKAT', icon: Icons.near_me_rounded, onTap: onOpenDetail),
          ],
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: OutlinedButton.icon(onPressed: onOpenList, icon: const Icon(Icons.map_outlined, size: 17), label: const Text('Jelajahi peta'))),
            const SizedBox(width: 9),
            Expanded(child: FilledButton.icon(onPressed: onCreateReport, style: FilledButton.styleFrom(backgroundColor: const Color(0xFFDC3B3B), foregroundColor: Colors.white),
              icon: const Icon(Icons.add_location_alt_rounded, size: 17), label: const Text('Lapor banjir'))),
          ]),
        ],
      )),
    );
  }

  static IconData _weatherIcon(WeatherSnapshot? weather) {
    if (weather == null) return Icons.cloud_queue_rounded;
    if (weather.weatherCode >= 95) return Icons.thunderstorm_rounded;
    if (weather.weatherCode >= 51 || weather.precipitationMm > .1) return Icons.umbrella_rounded;
    if (weather.weatherCode >= 1) return Icons.cloud_rounded;
    return Icons.wb_sunny_rounded;
  }
}

class _SeverityTile extends StatelessWidget {
  const _SeverityTile({required this.label, required this.count, required this.color, required this.background, required this.icon});
  final String label; final int count; final Color color, background; final IconData icon;
  @override
  Widget build(BuildContext context) => Container(padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 9),
    decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(15)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [Icon(icon, size: 13, color: color), const SizedBox(width: 4), Text(label, style: TextStyle(color: color, fontSize: 8.5, fontWeight: FontWeight.w900, letterSpacing: .4))]),
      const SizedBox(height: 5), Text('$count', style: TextStyle(color: color, fontSize: 22, height: 1, fontWeight: FontWeight.w900)),
      const SizedBox(height: 3), Text('titik aktif', style: TextStyle(color: color.withValues(alpha: .8), fontSize: 9)),
    ]));
}

class _ReportHighlightCard extends ConsumerWidget {
  const _ReportHighlightCard({required this.report, required this.label, required this.icon, this.onTap});
  final FloodReport report; final String label; final IconData icon; final VoidCallback? onTap;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final severity = report.severity;
    final area = ref.watch(_areaNameProvider('${report.latitude},${report.longitude}'));
    return Material(color: Theme.of(context).colorScheme.surface, borderRadius: BorderRadius.circular(15),
      child: InkWell(onTap: onTap, borderRadius: BorderRadius.circular(15), child: Container(
        padding: const EdgeInsets.all(12), decoration: BoxDecoration(borderRadius: BorderRadius.circular(15), border: Border.all(color: Theme.of(context).colorScheme.outlineVariant)),
        child: Row(children: [
          Container(width: 39, height: 39, decoration: BoxDecoration(color: severity.badgeBackground, borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: severity.color, size: 20)),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: const TextStyle(color: Color(0xFF087E8B), fontSize: 8.5, fontWeight: FontWeight.w900, letterSpacing: .6)),
            const SizedBox(height: 3), Text(report.description.trim().isEmpty ? 'Lokasi laporan banjir' : report.description,
              maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800)),
            const SizedBox(height: 3), Text(area.when(
              data: (name) => name?.isNotEmpty == true ? name! : '${report.latitude.toStringAsFixed(5)}, ${report.longitude.toStringAsFixed(5)}',
              loading: () => 'Mengambil detail alamat...',
              error: (_, __) => '${report.latitude.toStringAsFixed(5)}, ${report.longitude.toStringAsFixed(5)}',
            ), maxLines: 1, overflow: TextOverflow.ellipsis,
              style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 9.5)),
          ])),
          const SizedBox(width: 8), Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Container(padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4), decoration: BoxDecoration(color: severity.badgeBackground, borderRadius: BorderRadius.circular(7)),
              child: Text(severity.label.toUpperCase(), style: TextStyle(color: severity.badgeForeground, fontSize: 8, fontWeight: FontWeight.w900))),
            const SizedBox(height: 5), Text('${report.waterLevelCm} cm', style: TextStyle(color: severity.color, fontSize: 13, fontWeight: FontWeight.w900)),
          ]),
        ]),
      )));
  }
}

class _InfoMessage extends StatelessWidget {
  const _InfoMessage({required this.icon, required this.title, required this.subtitle, this.action, this.onTap});
  final IconData icon; final String title, subtitle; final String? action; final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Container(padding: const EdgeInsets.all(13), decoration: BoxDecoration(
    color: Theme.of(context).colorScheme.surface, borderRadius: BorderRadius.circular(15), border: Border.all(color: Theme.of(context).colorScheme.outlineVariant)),
    child: Row(children: [Icon(icon, color: const Color(0xFF087E8B), size: 25), const SizedBox(width: 10),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800)),
        const SizedBox(height: 3), Text(subtitle, style: TextStyle(fontSize: 10, color: Theme.of(context).colorScheme.onSurfaceVariant))])),
      if (action != null) TextButton(onPressed: onTap, child: Text(action!, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800))),
    ]));
}

class _GlassIconButton extends StatelessWidget {
  const _GlassIconButton({required this.icon, required this.onTap});
  final IconData icon; final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(color: Colors.white.withValues(alpha: .16), borderRadius: BorderRadius.circular(13),
    child: InkWell(onTap: onTap, borderRadius: BorderRadius.circular(13), child: SizedBox(width: 40, height: 40,
      child: Icon(icon, color: Colors.white, size: 20))));
}

class _MapActionButton extends StatelessWidget {
  const _MapActionButton({required this.icon, required this.label, required this.onTap});
  final IconData icon; final String label; final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(color: Colors.white, elevation: 5, borderRadius: BorderRadius.circular(13),
    child: InkWell(onTap: onTap, borderRadius: BorderRadius.circular(13), child: Padding(padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
      child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(icon, color: const Color(0xFF087E8B), size: 17), const SizedBox(width: 6),
        Text(label, style: const TextStyle(color: Color(0xFF183B56), fontSize: 10, fontWeight: FontWeight.w800))]))));
}
