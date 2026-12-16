import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/utils/distance_util.dart';
import '../../../../core/widgets/app_skeleton.dart';
import '../../../../core/widgets/app_state_view.dart';
import '../../domain/flood_report.dart';
import '../../domain/flood_severity.dart';
import '../../domain/report_filter.dart';
import '../providers/map_providers.dart';
import '../widgets/map_filter_sheet.dart';
import '../widgets/report_detail_bottom_sheet.dart';
import '../widgets/report_list_card.dart';

/// Halaman daftar laporan banjir dengan ringkasan, pencarian, & urut Terbaru/Terdekat.
class ReportListPage extends ConsumerStatefulWidget {
  const ReportListPage({super.key, this.confirmationBuilder});

  final Widget Function(FloodReport report)? confirmationBuilder;

  @override
  ConsumerState<ReportListPage> createState() => _ReportListPageState();
}

class _ReportListPageState extends ConsumerState<ReportListPage> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filter = ref.watch(reportFilterProvider);
    final reportsAsync = ref.watch(sortedReportsProvider);
    final userLoc = ref.watch(userLocationProvider).asData?.value;
    final isOfflineCache = ref.watch(isUsingOfflineCacheProvider);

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
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
            child: TextField(
              controller: _searchController,
              onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
              decoration: InputDecoration(
                hintText: 'Cari jalan atau kata kunci laporan...',
                prefixIcon: const Icon(Icons.search_rounded),
                isDense: true,
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        tooltip: 'Bersihkan',
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                        icon: const Icon(Icons.close_rounded),
                      )
                    : null,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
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
          Expanded(
            child: reportsAsync.when(
              loading: () => const ReportListSkeleton(),
              error: (err, _) => AppErrorState(
                message: mapToAppFailure(err).message,
                onRetry: () => ref.invalidate(reportsStreamProvider),
              ),
              data: (allReports) {
                final reports = _query.isEmpty
                    ? allReports
                    : allReports
                          .where(
                            (r) => r.description.toLowerCase().contains(_query),
                          )
                          .toList();
                final activeCount = reports.where((r) => r.isActiveAt()).length;
                final heavyCount = reports
                    .where(
                      (r) =>
                          r.isActiveAt() && r.severity == FloodSeverity.heavy,
                    )
                    .length;

                if (reports.isEmpty) {
                  return AppEmptyState(
                    icon: Icons.water_drop_outlined,
                    title: _query.isNotEmpty
                        ? 'Tidak Ada Laporan Cocok'
                        : 'Belum Ada Laporan Sesuai Filter',
                    message: _query.isNotEmpty
                        ? 'Coba kata kunci wilayah lain atau bersihkan pencarian.'
                        : 'Tidak ada titik banjir pada rentang waktu atau keparahan yang dipilih.',
                    actionLabel: _query.isNotEmpty
                        ? 'Bersihkan Pencarian'
                        : 'Reset Filter',
                    onAction: () {
                      if (_query.isNotEmpty) {
                        _searchController.clear();
                        setState(() => _query = '');
                      } else {
                        ref.read(reportFilterProvider.notifier).reset();
                      }
                    },
                  );
                }

                return RefreshIndicator(
                  onRefresh: () async {
                    ref.invalidate(reportsStreamProvider);
                    await ref.read(userLocationProvider.notifier).refresh();
                  },
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                    itemCount: reports.length + 1,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      if (index == 0) {
                        return Column(
                          children: [
                            if (isOfflineCache)
                              Container(
                                width: double.infinity,
                                margin: const EdgeInsets.only(bottom: 8),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.tertiaryContainer,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  'Mode offline: menampilkan data tersimpan terakhir.',
                                  style: Theme.of(context).textTheme.labelMedium
                                      ?.copyWith(
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.onTertiaryContainer,
                                        fontWeight: FontWeight.w700,
                                      ),
                                ),
                              ),
                            _SummaryBanner(
                              total: reports.length,
                              activeCount: activeCount,
                              heavyCount: heavyCount,
                            ),
                          ],
                        );
                      }
                      final report = reports[index - 1];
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
                          confirmationSection: widget.confirmationBuilder?.call(
                            report,
                          ),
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

class _SummaryBanner extends StatelessWidget {
  const _SummaryBanner({
    required this.total,
    required this.activeCount,
    required this.heavyCount,
  });

  final int total;
  final int activeCount;
  final int heavyCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Row(
        children: [
          Text(
            '$total laporan',
            style: theme.textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w800,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(width: 10),
          Text(
            '• $activeCount aktif',
            style: theme.textTheme.labelMedium?.copyWith(
              color: colors.primary,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          if (heavyCount > 0) ...[
            const SizedBox(width: 10),
            Text(
              '• $heavyCount berat',
              style: theme.textTheme.labelMedium?.copyWith(
                color: colors.error,
                fontWeight: FontWeight.w800,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
