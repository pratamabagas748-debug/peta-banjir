import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/flood_report.dart';
import '../../domain/flood_severity.dart';

/// Badge tingkat keparahan banjir dengan kontras tinggi dan label semantik.
class SeverityBadge extends StatelessWidget {
  const SeverityBadge({
    super.key,
    required this.severity,
    this.waterLevelCm,
  });

  final FloodSeverity severity;
  final int? waterLevelCm;

  @override
  Widget build(BuildContext context) {
    final text = waterLevelCm != null
        ? '${severity.label} • $waterLevelCm cm'
        : '${severity.label} (${severity.rangeLabel})';

    return Semantics(
      label: 'Tingkat keparahan banjir: $text',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: severity.badgeBackground,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: severity.color.withValues(alpha: 0.45),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: severity.color,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              text,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: severity.badgeForeground,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Badge status laporan aktif atau sudah surut.
class ReportStatusBadge extends StatelessWidget {
  const ReportStatusBadge({super.key, required this.status});

  final ReportStatus status;

  @override
  Widget build(BuildContext context) {
    final isReceded = status == ReportStatus.receded;
    final bg = isReceded
        ? AppColors.statusRecededBg
        : Theme.of(context).colorScheme.primaryContainer;
    final fg = isReceded
        ? AppColors.statusRecededText
        : Theme.of(context).colorScheme.onPrimaryContainer;

    return Semantics(
      label: 'Status banjir: ${status.label}',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isReceded ? Icons.check_circle_outline : Icons.waves_rounded,
              size: 14,
              color: fg,
            ),
            const SizedBox(width: 4),
            Text(
              status.label,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: fg,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
