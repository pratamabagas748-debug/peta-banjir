import 'package:flutter/material.dart';

/// Palet warna field-telemetry PetaBanjir dengan kontras tinggi untuk darurat.
class AppColors {
  const AppColors._();

  /// Aksen utama (Hydro Cobalt/Teal) & warna darurat.
  static const Color primaryLight = Color(0xFF0369A1);
  static const Color primaryDark = Color(0xFF38BDF8);
  static const Color emergencyAction = Color(0xFFDC2626);

  /// Permukaan netral terkalibrasi (bukan abu-abu kebiruan default).
  static const Color lightBg = Color(0xFFF3F4F6);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightBorder = Color(0xFFE2E8F0);
  static const Color lightInk = Color(0xFF0F172A);
  static const Color lightMuted = Color(0xFF475569);

  static const Color darkBg = Color(0xFF0B1016);
  static const Color darkSurface = Color(0xFF131A23);
  static const Color darkSurfaceHigh = Color(0xFF1B2430);
  static const Color darkBorder = Color(0xFF263241);
  static const Color darkInk = Color(0xFFF1F5F9);
  static const Color darkMuted = Color(0xFF94A3B8);

  /// Warna tingkat keparahan banjir.
  static const Color severityLight = Color(0xFFD97706); // Amber tegas (kontras tinggi)
  static const Color severityLightBg = Color(0xFFFEF3C7);
  static const Color severityLightText = Color(0xFF78350F);

  static const Color severityModerate = Color(0xFFEA580C); // Oranye
  static const Color severityModerateBg = Color(0xFFFFEDD5);
  static const Color severityModerateText = Color(0xFF7C2D12);

  static const Color severityHeavy = Color(0xFFDC2626); // Merah darurat
  static const Color severityHeavyBg = Color(0xFFFEE2E2);
  static const Color severityHeavyText = Color(0xFF7F1D1D);

  /// Warna status surut / selesai.
  static const Color statusReceded = Color(0xFF15803D);
  static const Color statusRecededBg = Color(0xFFDCFCE7);
  static const Color statusRecededText = Color(0xFF14532D);
}
