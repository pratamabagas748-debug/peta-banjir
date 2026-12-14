/// Encoder geohash base32 murni Dart untuk pengindeksan lokasi laporan.
class GeohashUtil {
  const GeohashUtil._();

  static const String _base32 = '0123456789bcdefghjkmnpqrstuvwxyz';

  /// Menghasilkan geohash sepanjang [precision] karakter (default 7, ~150m).
  static String encode(
    double latitude,
    double longitude, {
    int precision = 7,
  }) {
    var minLat = -90.0;
    var maxLat = 90.0;
    var minLon = -180.0;
    var maxLon = 180.0;

    var isEven = true;
    var bit = 0;
    var ch = 0;
    final buffer = StringBuffer();

    while (buffer.length < precision) {
      if (isEven) {
        final mid = (minLon + maxLon) / 2;
        if (longitude >= mid) {
          ch |= 1 << (4 - bit);
          minLon = mid;
        } else {
          maxLon = mid;
        }
      } else {
        final mid = (minLat + maxLat) / 2;
        if (latitude >= mid) {
          ch |= 1 << (4 - bit);
          minLat = mid;
        } else {
          maxLat = mid;
        }
      }

      isEven = !isEven;
      if (bit < 4) {
        bit++;
      } else {
        buffer.write(_base32[ch]);
        bit = 0;
        ch = 0;
      }
    }

    return buffer.toString();
  }
}
