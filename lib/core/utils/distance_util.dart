import 'dart:math' as math;

/// Utilitas perhitungan jarak geografis dengan formula Haversine.
class DistanceUtil {
  const DistanceUtil._();

  static const double _earthRadiusMeters = 6371000.0;

  /// Mengembalikan jarak dalam meter antara dua koordinat.
  static double metersBetween(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    final dLat = _degToRad(lat2 - lat1);
    final dLon = _degToRad(lon2 - lon1);
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_degToRad(lat1)) *
            math.cos(_degToRad(lat2)) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return _earthRadiusMeters * c;
  }

  /// Format jarak ramah pengguna dalam Bahasa Indonesia.
  static String formatDistance(double meters) {
    if (meters < 1000) {
      return '${meters.round()} m';
    }
    final km = meters / 1000.0;
    final formatted = km < 10
        ? km.toStringAsFixed(1).replaceAll('.', ',')
        : km.round().toString();
    return '$formatted km';
  }

  static double _degToRad(double deg) => deg * (math.pi / 180.0);
}
