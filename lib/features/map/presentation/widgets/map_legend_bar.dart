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

    return Container(
      decoration: BoxDecoration(
        color: colors.surface.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.outlineVariant),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(12, 8, 8, 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: reportCount > 0 ? colors.error : colors.primary,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          '$reportCount Titik Banjir',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.2,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '• ${filter.timeRange.label}',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: colors.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (isDemoMode) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: colors.tertiaryContainer,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'DEMO',
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontSize: 10,
                                color: colors.onTertiaryContainer,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (weather != null)
                      Text(
                        '${weather!.label} • ${weather!.precipitationMm.toStringAsFixed(1)} mm/jam',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colors.onSurfaceVariant,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Cari wilayah atau alamat',
                onPressed: onOpenSearch,
                icon: Icon(
                  Icons.search_rounded,
                  size: 20,
                  color: colors.onSurface,
                ),
              ),
              IconButton(
                tooltip: showHeatmap
                    ? 'Sembunyikan heatmap'
                    : 'Tampilkan heatmap',
                onPressed: onToggleHeatmap,
                icon: Icon(
                  Icons.layers_rounded,
                  size: 20,
                  color: showHeatmap ? colors.primary : colors.onSurfaceVariant,
                ),
              ),
              IconButton(
                tooltip: 'Filter lengkap',
                onPressed: onOpenFilterSheet,
                icon: Icon(
                  Icons.tune_rounded,
                  size: 20,
                  color: colors.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: FloodSeverity.values.map((severity) {
                final selected = filter.severities.contains(severity);
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: _SeverityTogglePill(
                    severity: severity,
                    selected: selected,
                    onTap: () => onToggleSeverity(severity),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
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
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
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
