import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/utils/distance_util.dart';
import '../../../../core/widgets/app_skeleton.dart';
import '../../../../core/widgets/app_state_view.dart';
import '../../domain/flood_report.dart';
import '../../domain/report_filter.dart';
import '../providers/map_providers.dart';
import '../widgets/map_filter_sheet.dart';
import '../widgets/report_detail_bottom_sheet.dart';
import '../widgets/report_list_card.dart';

/// Halaman daftar laporan banjir dengan pengurutan Terbaru / Terdekat & pull-to-refresh.
class ReportListPage extends ConsumerWidget {
  const ReportListPage({super.key, this.confirmationBuilder});

  final Widget Function(FloodReport report)? confirmationBuilder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(reportFilterProvider);
    final reportsAsync = ref.watch(sortedReportsProvider);
    final userLoc = ref.watch(userLocationProvider).asData?.value;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Daftar Laporan Banjir'),
        actions: [
          IconButton(
            tooltip: 'Filter laporan',
            onPressed: () => MapFilterSheet.show(context),
            icon: const Icon(Icons.tune_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: SegmentedButton<ReportSortOrder>(
                    segments: ReportSortOrder.values
                        .map(
                          (order) => ButtonSegment<ReportSortOrder>(
                            value: order,
                            label: Text(order.label),
                            icon: Icon(
                              order == ReportSortOrder.newest
                                  ? Icons.schedule_rounded
                                  : Icons.near_me_rounded,
                            ),
                          ),
                        )
                        .toList(),
                    selected: {filter.sortOrder},
                    onSelectionChanged: (set) {
                      if (set.isNotEmpty) {
                        ref
                            .read(reportFilterProvider.notifier)
                            .setSortOrder(set.first);
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: reportsAsync.when(
              loading: () => const ReportListSkeleton(),
              error: (err, _) => AppErrorState(
                message: mapToAppFailure(err).message,
                onRetry: () => ref.invalidate(reportsStreamProvider),
              ),
              data: (reports) {
                if (reports.isEmpty) {
                  return AppEmptyState(
                    icon: Icons.water_drop_outlined,
                    title: 'Belum Ada Laporan Sesuai Filter',
                    message:
                        'Tidak ada titik banjir pada rentang waktu atau keparahan yang dipilih.',
                    actionLabel: 'Reset Filter',
                    onAction: () =>
                        ref.read(reportFilterProvider.notifier).reset(),
                  );
                }

                return RefreshIndicator(
                  onRefresh: () async {
                    ref.invalidate(reportsStreamProvider);
                    await ref.read(userLocationProvider.notifier).refresh();
                  },
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                    itemCount: reports.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final report = reports[index];
                      final distance = userLoc != null
                          ? DistanceUtil.metersBetween(
                              userLoc.latitude,
                              userLoc.longitude,
                              report.latitude,
                              report.longitude,
                            )
                          : null;

                      return ReportListCard(
                        report: report,
                        distanceMeters: distance,
                        onTap: () => ReportDetailBottomSheet.show(
                          context,
                          report,
                          confirmationSection:
                              confirmationBuilder?.call(report),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'list_report_fab',
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        onPressed: () => context.push('/report'),
        backgroundColor: Theme.of(context).colorScheme.error,
        foregroundColor: Theme.of(context).colorScheme.onError,
        icon: const Icon(Icons.campaign_rounded),
        label: const Text(
          'Lapor Banjir',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
    );
  }
}
