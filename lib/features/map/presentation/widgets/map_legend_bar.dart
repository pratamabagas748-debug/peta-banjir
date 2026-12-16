import 'package:flutter/material.dart';

import '../../data/open_meteo_weather_service.dart';
import '../../domain/flood_severity.dart';
import '../../domain/report_filter.dart';

/// HUD ringkas di atas peta: jumlah titik aktif, info curah hujan, & filter cepat.
class MapTopFilterBar extends StatelessWidget {
  const MapTopFilterBar({
    super.key,
    required this.filter,
    required this.reportCount,
    required this.isDemoMode,
    required this.showHeatmap,
    this.weather,
    required this.onToggleSeverity,
    required this.onToggleHeatmap,
    required this.onOpenSearch,
    required this.onOpenFilterSheet,
  });

  final ReportFilter filter;
  final int reportCount;
  final bool isDemoMode;
  final bool showHeatmap;
  final WeatherSnapshot? weather;
  final ValueChanged<FloodSeverity> onToggleSeverity;
  final VoidCallback onToggleHeatmap;
  final VoidCallback onOpenSearch;
  final VoidCallback onOpenFilterSheet;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: colors.outlineVariant.withValues(alpha: .7)),
        boxShadow: [
          BoxShadow(color: const Color(0xFF102A43).withValues(alpha: isDark ? .28 : .14), blurRadius: 28, offset: const Offset(0, 10)),
          BoxShadow(color: Colors.white.withValues(alpha: isDark ? 0 : .75), blurRadius: 1, offset: const Offset(0, 1)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(25),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(16, 15, 10, 14),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: isDark ? [const Color(0xFF102B46), const Color(0xFF123D5A)] : [const Color(0xFF075985), const Color(0xFF0E7490)],
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 42, height: 42,
                    decoration: BoxDecoration(color: Colors.white.withValues(alpha: .16), borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.white.withValues(alpha: .18))),
                    child: const Icon(Icons.water_drop_rounded, color: Colors.white, size: 23),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('PETA BANJIR', style: TextStyle(color: Colors.white, fontSize: 10, letterSpacing: 1.6, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 3),
                      Text('$reportCount titik terpantau', style: const TextStyle(color: Colors.white, fontSize: 17, height: 1.1, fontWeight: FontWeight.w800, letterSpacing: -.35)),
                      const SizedBox(height: 3),
                      Text(weather == null ? 'Pantau kondisi banjir di sekitarmu' : '${weather!.label}  ·  ${weather!.precipitationMm.toStringAsFixed(1)} mm/jam', style: TextStyle(color: Colors.white.withValues(alpha: .78), fontSize: 11, fontWeight: FontWeight.w500)),
                    ]),
                  ),
                  if (isDemoMode) Container(margin: const EdgeInsets.only(right: 4), padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5), decoration: BoxDecoration(color: const Color(0xFFFFD166), borderRadius: BorderRadius.circular(20)), child: const Text('DEMO', style: TextStyle(color: Color(0xFF603B00), fontSize: 9, fontWeight: FontWeight.w900))),
                  _HeaderAction(icon: Icons.search_rounded, tooltip: 'Cari lokasi', onTap: onOpenSearch),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 13),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  const Text('TINGKAT BANJIR', style: TextStyle(fontSize: 10, letterSpacing: 1.15, fontWeight: FontWeight.w900, color: Color(0xFF64748B))),
                  const Spacer(),
                  Text(filter.timeRange.label, style: TextStyle(fontSize: 10, color: colors.onSurfaceVariant, fontWeight: FontWeight.w700)),
                  const SizedBox(width: 4),
                  _SmallAction(icon: Icons.tune_rounded, tooltip: 'Filter lengkap', onTap: onOpenFilterSheet),
                  const SizedBox(width: 5),
                  _SmallAction(icon: showHeatmap ? Icons.layers_rounded : Icons.layers_outlined, tooltip: 'Tampilkan/sembunyikan heatmap', active: showHeatmap, onTap: onToggleHeatmap),
                ]),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(children: FloodSeverity.values.map((severity) {
                    final selected = filter.severities.contains(severity);
                    return Padding(padding: const EdgeInsets.only(right: 7), child: _SeverityTogglePill(severity: severity, selected: selected, onTap: () => onToggleSeverity(severity)));
                  }).toList()),
                ),
              ]),
            ),
          ],
        ),
      ),
    );
  }

}

class _SeverityTogglePill extends StatelessWidget {
  const _SeverityTogglePill({
    required this.severity,
    required this.selected,
    required this.onTap,
  });

  final FloodSeverity severity;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: selected ? severity.badgeBackground : colors.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(30),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(30),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(30),
            border: Border.all(
              color: selected
                  ? severity.color.withValues(alpha: 0.6)
                  : colors.outlineVariant,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: selected ? severity.color : colors.onSurfaceVariant,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                '${severity.label} (${severity.rangeLabel})',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: selected
                      ? severity.badgeForeground
                      : colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}


class _HeaderAction extends StatelessWidget {
  const _HeaderAction({required this.icon, required this.tooltip, required this.onTap});
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: tooltip, onPressed: onTap,
    style: IconButton.styleFrom(backgroundColor: Colors.white.withValues(alpha: .14), foregroundColor: Colors.white, fixedSize: const Size(42, 42), padding: EdgeInsets.zero),
    icon: Icon(icon, size: 21),
  );
}

class _SmallAction extends StatelessWidget {
  const _SmallAction({required this.icon, required this.tooltip, required this.onTap, this.active = false});
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final bool active;
  @override
  Widget build(BuildContext context) => Tooltip(message: tooltip, child: InkWell(
    onTap: onTap, borderRadius: BorderRadius.circular(10),
    child: Container(width: 32, height: 30, decoration: BoxDecoration(color: active ? const Color(0xFFE0F2FE) : Theme.of(context).colorScheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(10)), child: Icon(icon, size: 17, color: active ? const Color(0xFF0369A1) : Theme.of(context).colorScheme.onSurfaceVariant)),
  ));
}
