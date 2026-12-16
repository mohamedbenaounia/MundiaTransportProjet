import 'package:flutter/material.dart';

class AppColors {
  static const Color primary = Color(0xFF485E92);
  static const Color headerDark = Color(0xFF273452);
  static const Color headerMid = Color(0xFF394B75);
  static const Color background = Color(0xFFF4F6FA);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color border = Color(0xFFE2E8F0);
  static const Color textPrimary = Color(0xFF1E293B);
  static const Color textSecondary = Color(0xFF64748B);

  // WCAG AA compliant semantic colors (Section 4.2 & 6.1)
  static const Color error = Color(0xFFA42626);
  static const Color errorBg = Color(0xFFFCE8E8);
  static const Color warning = Color(0xFF815100);
  static const Color warningBg = Color(0xFFFFEDC7);
  static const Color success = Color(0xFF166534);
  static const Color successBg = Color(0xFFDCFCE7);
  static const Color info = Color(0xFF1E3A8A);
  static const Color infoBg = Color(0xFFDBEAFE);

  static Color zoneColor(String zoneId) {
    switch (zoneId) {
      case 'zone_ainsbaa':
        return const Color(0xFF0F766E);
      case 'zone_sidimoumen':
        return const Color(0xFF6D28D9);
      default:
        return const Color(0xFF1E3A8A);
    }
  }

  static Color zoneBgColor(String zoneId) {
    switch (zoneId) {
      case 'zone_ainsbaa':
        return const Color(0xFFCCFBF1);
      case 'zone_sidimoumen':
        return const Color(0xFFEDE9FE);
      default:
        return const Color(0xFFDBEAFE);
    }
  }
}

class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
}

class AppTheme {
  static ThemeData light() {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        primary: AppColors.primary,
        surface: AppColors.surface,
        error: AppColors.error,
      ),
      scaffoldBackgroundColor: AppColors.background,
    );

    return base.copyWith(
      textTheme: base.textTheme.copyWith(
        headlineMedium: const TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
          height: 1.25,
        ),
        titleMedium: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
          height: 1.3,
        ),
        bodyMedium: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w400,
          color: AppColors.textPrimary,
          height: 1.4,
        ),
        bodySmall: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w400,
          color: AppColors.textSecondary,
          height: 1.35,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.border),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.8),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.error, width: 1.6),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.error, width: 1.8),
        ),
      ),
    );
  }
}
