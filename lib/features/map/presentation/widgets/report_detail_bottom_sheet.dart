import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/date_formatter.dart';
import '../../../../core/utils/distance_util.dart';
import '../../../../core/widgets/app_network_image.dart';
import '../../domain/flood_report.dart';
import '../providers/map_providers.dart';
import 'severity_badge.dart';
import 'water_depth_meter.dart';

/// Bottom sheet detail laporan banjir ketika marker atau kartu ditekan.
class ReportDetailBottomSheet extends ConsumerWidget {
  const ReportDetailBottomSheet({
    super.key,
    required this.report,
    this.confirmationSection,
  });

  final FloodReport report;
  final Widget? confirmationSection;

  static Future<void> show(
    BuildContext context,
    FloodReport report, {
    Widget? confirmationSection,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => ReportDetailBottomSheet(
        report: report,
        confirmationSection: confirmationSection,
      ),
    );
  }

  void _openPhotoViewer(BuildContext context, String url) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog.fullscreen(
        backgroundColor: Colors.black,
        child: Stack(
          children: [
            Center(
              child: InteractiveViewer(
                child: AppNetworkImage(
                  url: url,
                  fit: BoxFit.contain,
                  borderRadius: 0,
                ),
              ),
            ),
            Positioned(
              top: 16,
              right: 16,
              child: IconButton.filled(
                style: IconButton.styleFrom(backgroundColor: Colors.black54),
                onPressed: () => Navigator.of(ctx).pop(),
                icon: const Icon(Icons.close, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final liveReport =
        ref
            .watch(reportsStreamProvider)
            .asData
            ?.value
            .where((r) => r.id == report.id)
            .firstOrNull ??
        report;
    final userLoc = ref.watch(userLocationProvider).asData?.value;
    final distanceMeters = userLoc != null
        ? DistanceUtil.metersBetween(
            userLoc.latitude,
            userLoc.longitude,
            liveReport.latitude,
            liveReport.longitude,
          )
        : null;
    final effectiveStatus = liveReport.effectiveStatus();
    final coordText =
        '${liveReport.latitude.toStringAsFixed(5)}, ${liveReport.longitude.toStringAsFixed(5)}';

    return DraggableScrollableSheet(
      initialChildSize: 0.68,
      minChildSize: 0.42,
      maxChildSize: 0.94,
      expand: false,
      builder: (context, scrollController) {
        return ListView(
          controller: scrollController,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                SeverityBadge(severity: liveReport.severity),
                ReportStatusBadge(status: effectiveStatus),
                if (liveReport.isExpired() &&
                    liveReport.status == ReportStatus.active)
                  Chip(
                    label: const Text('Kedaluwarsa > 24 jam'),
                    visualDensity: VisualDensity.compact,
                    backgroundColor: colors.surfaceContainerHighest,
                  ),
              ],
            ),
            const SizedBox(height: 12),
            WaterDepthMeter(
              waterLevelCm: liveReport.waterLevelCm,
              severity: liveReport.severity,
            ),
            const SizedBox(height: 12),
            Text(
              liveReport.severity.guidance,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              liveReport.description,
              style: theme.textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.w500,
                height: 1.4,
              ),
            ),
            if (liveReport.photoUrls.isNotEmpty) ...[
              const SizedBox(height: 14),
              SizedBox(
                height: 170,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: liveReport.photoUrls.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(width: 10),
                  itemBuilder: (context, index) {
                    final photoUrl = liveReport.photoUrls[index];
                    return GestureDetector(
                      onTap: () => _openPhotoViewer(context, photoUrl),
                      child: AppNetworkImage(
                        url: photoUrl,
                        width: liveReport.photoUrls.length == 1 ? 280 : 210,
                        height: 170,
                      ),
                    );
                  },
                ),
              ),
            ],
            const SizedBox(height: 14),
            _InfoRow(
              icon: Icons.schedule_rounded,
              label:
                  '${DateFormatter.formatRelative(liveReport.createdAt)} • ${DateFormatter.formatDateTime(liveReport.createdAt)}',
            ),
            if (distanceMeters != null) ...[
              const SizedBox(height: 6),
              _InfoRow(
                icon: Icons.near_me_rounded,
                label:
                    'Sekitar ${DistanceUtil.formatDistance(distanceMeters)} dari posisi Anda',
              ),
            ],
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: _InfoRow(
                    icon: Icons.location_on_outlined,
                    label: coordText,
                  ),
                ),
                TextButton.icon(
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: coordText));
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Koordinat disalin.')),
                    );
                  },
                  icon: const Icon(Icons.copy_rounded, size: 16),
                  label: const Text('Salin'),
                ),
              ],
            ),
            const Divider(height: 24),
            Row(
              children: [
                Expanded(
                  child: _StatPill(
                    label: 'Konfirmasi Banjir',
                    count: liveReport.confirmCount,
                    color: colors.primary,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _StatPill(
                    label: 'Laporan Surut',
                    count: liveReport.recedeCount,
                    color: const Color(0xFF15803D),
                  ),
                ),
              ],
            ),
            if (confirmationSection != null) ...[
              const SizedBox(height: 16),
              confirmationSection!,
            ],
          ],
        );
      },
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 17, color: theme.colorScheme.onSurfaceVariant),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({
    required this.label,
    required this.count,
    required this.color,
  });

  final String label;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$count warga',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: color,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 2),
          Text(label, style: theme.textTheme.labelSmall),
        ],
      ),
    );
  }
}
