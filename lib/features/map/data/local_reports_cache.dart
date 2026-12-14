import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/app_constants.dart';
import '../domain/flood_report.dart';
import 'flood_report_dto.dart';

/// Cache lokal laporan terakhir untuk dukungan tampilan offline sementara.
class LocalReportsCache {
  LocalReportsCache(this._prefs);

  final SharedPreferences _prefs;

  Future<void> saveReports(List<FloodReport> reports) async {
    final encoded = jsonEncode(
      reports.take(100).map(FloodReportDto.toJson).toList(),
    );
    await _prefs.setString(AppConstants.prefCachedReports, encoded);
  }

  List<FloodReport> loadReports() {
    final raw = _prefs.getString(AppConstants.prefCachedReports);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(FloodReportDto.fromMap)
          .toList();
    } catch (_) {
      return const [];
    }
  }
}
