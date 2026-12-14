import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/flood_severity.dart';
import '../../domain/report_filter.dart';
import '../providers/map_providers.dart';

/// Bottom sheet filter peta & daftar laporan banjir.
class MapFilterSheet extends ConsumerWidget {
  const MapFilterSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => const MapFilterSheet(),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(reportFilterProvider);
    final notifier = ref.read(reportFilterProvider.notifier);
    final theme = Theme.of(context);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'Filter Laporan Banjir',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                TextButton(
                  onPressed: notifier.reset,
                  child: const Text('Reset'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Tingkat Keparahan',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: FloodSeverity.values.map((sev) {
                final selected = filter.severities.contains(sev);
                return FilterChip(
                  selected: selected,
                  label: Text('${sev.label} (${sev.rangeLabel})'),
                  avatar: CircleAvatar(
                    backgroundColor: sev.color,
                    radius: 6,
                  ),
                  onSelected: (_) => notifier.toggleSeverity(sev),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            Text(
              'Rentang Waktu',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            SegmentedButton<TimeRangeFilter>(
              segments: TimeRangeFilter.values
                  .map(
                    (range) => ButtonSegment<TimeRangeFilter>(
                      value: range,
                      label: Text(range.label),
                    ),
                  )
                  .toList(),
              selected: {filter.timeRange},
              onSelectionChanged: (set) {
                if (set.isNotEmpty) {
                  notifier.setTimeRange(set.first);
                }
              },
            ),
            const SizedBox(height: 12),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Tampilkan titik yang sudah surut'),
              subtitle: const Text(
                'Termasuk laporan yang surut atau melewati 24 jam',
              ),
              value: filter.includeReceded,
              onChanged: notifier.setIncludeReceded,
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Terapkan Filter'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
