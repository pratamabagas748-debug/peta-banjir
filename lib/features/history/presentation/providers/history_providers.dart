import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/presentation/auth_providers.dart';
import '../../../map/data/map_repository_providers.dart';
import '../../../map/domain/flood_report.dart';

final myReportsStreamProvider = StreamProvider<List<FloodReport>>((ref) {
  final userAsync = ref.watch(authControllerProvider);
  final user = userAsync.asData?.value;
  if (user == null) {
    return Stream.value(const <FloodReport>[]);
  }
  return ref.watch(floodReportRepositoryProvider).watchUserReports(user.uid);
});

class HistoryActionController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<void> toggleStatus(FloodReport report) async {
    final nextStatus = report.status == ReportStatus.active
        ? ReportStatus.receded
        : ReportStatus.active;
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref
          .read(floodReportRepositoryProvider)
          .updateReportStatus(reportId: report.id, status: nextStatus),
    );
  }

  Future<void> updateDetails({
    required String reportId,
    required int waterLevelCm,
    required String description,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref
          .read(floodReportRepositoryProvider)
          .updateReportDetails(
            reportId: reportId,
            waterLevelCm: waterLevelCm,
            description: description,
          ),
    );
  }

  Future<void> deleteReport(String reportId) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref
          .read(floodReportRepositoryProvider)
          .deleteReport(reportId: reportId),
    );
  }
}

final historyActionControllerProvider =
    AsyncNotifierProvider<HistoryActionController, void>(
      HistoryActionController.new,
    );
