import 'package:flutter/material.dart';

/// Palet warna field-telemetry PetaBanjir dengan kontras tinggi untuk darurat.
class AppColors {
  const AppColors._();

  /// Aksen utama (Hydro Cobalt/Teal) & warna darurat.
  static const Color primaryLight = Color(0xFF087E8B);
  static const Color primaryDark = Color(0xFF5EEAD4);
  static const Color emergencyAction = Color(0xFFDC3B3B);

  /// Permukaan netral terkalibrasi (bukan abu-abu kebiruan default).
  static const Color lightBg = Color(0xFFF3F8FA);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightBorder = Color(0xFFDCE7EC);
  static const Color lightInk = Color(0xFF102A43);
  static const Color lightMuted = Color(0xFF526579);

  static const Color darkBg = Color(0xFF0B1722);
  static const Color darkSurface = Color(0xFF101D2B);
  static const Color darkSurfaceHigh = Color(0xFF172B3B);
  static const Color darkBorder = Color(0xFF294052);
  static const Color darkInk = Color(0xFFF1F5F9);
  static const Color darkMuted = Color(0xFF94A3B8);

  /// Warna tingkat keparahan banjir.
  static const Color severityLight = Color(0xFFD97706); // Amber tegas (kontras tinggi)
  static const Color severityLightBg = Color(0xFFFEF3C7);
  static const Color severityLightText = Color(0xFF78350F);

  static const Color severityModerate = Color(0xFFEA580C); // Oranye
  static const Color severityModerateBg = Color(0xFFFFEDD5);
  static const Color severityModerateText = Color(0xFF7C2D12);

  static const Color severityHeavy = Color(0xFFDC3B3B); // Merah darurat
  static const Color severityHeavyBg = Color(0xFFFEE2E2);
  static const Color severityHeavyText = Color(0xFF7F1D1D);

  /// Warna status surut / selesai.
  static const Color statusReceded = Color(0xFF15803D);
  static const Color statusRecededBg = Color(0xFFDCFCE7);
  static const Color statusRecededText = Color(0xFF14532D);
}
