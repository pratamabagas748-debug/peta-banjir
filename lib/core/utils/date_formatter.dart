import 'package:intl/intl.dart';

/// Utilitas format tanggal & waktu relatif dalam locale Indonesia (`id_ID`).
class DateFormatter {
  const DateFormatter._();

  static String formatDateTime(DateTime dateTime) {
    return DateFormat('d MMM yyyy, HH:mm', 'id_ID').format(dateTime.toLocal());
  }

  static String formatShortTime(DateTime dateTime) {
    return DateFormat('HH:mm', 'id_ID').format(dateTime.toLocal());
  }

  static String formatRelative(DateTime dateTime, {DateTime? now}) {
    final reference = now ?? DateTime.now();
    final diff = reference.difference(dateTime);

    if (diff.inSeconds < 60) {
      return 'Baru saja';
    }
    if (diff.inMinutes < 60) {
      return '${diff.inMinutes} menit lalu';
    }
    if (diff.inHours < 24) {
      return '${diff.inHours} jam lalu';
    }
    if (diff.inDays == 1) {
      return 'Kemarin';
    }
    if (diff.inDays < 7) {
      return '${diff.inDays} hari lalu';
    }
    return formatDateTime(dateTime);
  }
}
