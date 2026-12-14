import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Tema Material 3 yang dikalibrasi manual (Terang & Gelap) dengan target sentuh >= 48dp.
class AppTheme {
  const AppTheme._();

  static ThemeData get light => _buildTheme(Brightness.light);

  static ThemeData get dark => _buildTheme(Brightness.dark);

  static ThemeData _buildTheme(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final colorScheme = isDark
        ? const ColorScheme.dark(
            primary: AppColors.primaryDark,
            onPrimary: Color(0xFF06283D),
            primaryContainer: Color(0xFF0C4A6E),
            onPrimaryContainer: Color(0xFFE0F2FE),
            secondary: Color(0xFF64748B),
            onSecondary: Colors.white,
            secondaryContainer: Color(0xFF1E293B),
            onSecondaryContainer: Color(0xFFE2E8F0),
            tertiary: Color(0xFFF59E0B),
            onTertiary: Color(0xFF451A03),
            tertiaryContainer: Color(0xFF451A03),
            onTertiaryContainer: Color(0xFFFEF3C7),
            error: Color(0xFFEF4444),
            onError: Colors.white,
            errorContainer: Color(0xFF7F1D1D),
            onErrorContainer: Color(0xFFFEE2E2),
            surface: AppColors.darkSurface,
            onSurface: AppColors.darkInk,
            onSurfaceVariant: AppColors.darkMuted,
            surfaceContainerHighest: AppColors.darkSurfaceHigh,
            outline: AppColors.darkBorder,
            outlineVariant: AppColors.darkBorder,
          )
        : const ColorScheme.light(
            primary: AppColors.primaryLight,
            onPrimary: Colors.white,
            primaryContainer: Color(0xFFE0F2FE),
            onPrimaryContainer: Color(0xFF0C4A6E),
            secondary: Color(0xFF475569),
            onSecondary: Colors.white,
            secondaryContainer: Color(0xFFE2E8F0),
            onSecondaryContainer: AppColors.lightInk,
            tertiary: Color(0xFFB45309),
            onTertiary: Colors.white,
            tertiaryContainer: Color(0xFFFEF3C7),
            onTertiaryContainer: Color(0xFF78350F),
            error: AppColors.emergencyAction,
            onError: Colors.white,
            errorContainer: Color(0xFFFEE2E2),
            onErrorContainer: Color(0xFF7F1D1D),
            surface: AppColors.lightSurface,
            onSurface: AppColors.lightInk,
            onSurfaceVariant: AppColors.lightMuted,
            surfaceContainerHighest: Color(0xFFEAECEF),
            outline: Color(0xFFCBD5E1),
            outlineVariant: AppColors.lightBorder,
          );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: isDark ? AppColors.darkBg : AppColors.lightBg,
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
        titleTextStyle: TextStyle(
          color: colorScheme.onSurface,
          fontSize: 19,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.4,
        ),
        shape: Border(
          bottom: BorderSide(color: colorScheme.outlineVariant),
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: colorScheme.surface,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: colorScheme.outlineVariant),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: colorScheme.outlineVariant,
        thickness: 1,
        space: 1,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size(48, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 48),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 48),
          side: BorderSide(color: colorScheme.outline),
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: const Size(48, 48),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark ? AppColors.darkSurfaceHigh : colorScheme.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: colorScheme.outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: colorScheme.outlineVariant),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 68,
        elevation: 0,
        backgroundColor: colorScheme.surface,
        indicatorColor: colorScheme.primaryContainer,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final active = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: active ? FontWeight.w700 : FontWeight.w500,
            color: active ? colorScheme.primary : colorScheme.onSurfaceVariant,
          );
        }),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
    );
  }
}
