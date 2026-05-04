import 'package:flutter/material.dart';

/// ─── Brand Colours ───────────────────────────────────────────────────────────
abstract class AppColors {
  // Brand
  static const primary = Color(0xFF4A8B6D);
  static const primaryHover = Color(0xFF3E765C);
  static const accent = Color(0xFF6FB090);

  // Surface / Background — cool blue-gray palette matching reference
  static const background = Color(0xFFEDF2F7);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceHover = Color(0xFFF1F5FB);
  static const cardSurface = Color(0xFFFFFFFF);
  static const border = Color(0xFFE2E8F0);

  // Text — slightly cooler tones
  static const textPrimary = Color(0xFF1A202C);
  static const textSecondary = Color(0xFF64748B);
  static const textHint = Color(0xFFADB5BD);

  // Semantic
  static const success = Color(0xFF16A34A);
  static const successSurface = Color(0xFFDCFCE7);
  static const warning = Color(0xFFD97706);
  static const warningSurface = Color(0xFFFEF3C7);
  static const info = Color(0xFF0284C7);
  static const infoSurface = Color(0xFFE0F2FE);
  static const error = Color(0xFFDC2626);
  static const errorSurface = Color(0xFFFEE2E2);

  // Dashboard accent palette (matching reference color variety)
  static const chartBlue = Color(0xFF3B82F6);
  static const chartPurple = Color(0xFF8B5CF6);
  static const chartOrange = Color(0xFFF59E0B);
  static const chartTeal = Color(0xFF14B8A6);
  static const chartPink = Color(0xFFEC4899);

  // Lead status
  static const statusNew = Color(0xFF64748B);
  static const statusAssigned = Color(0xFF3B82F6);
  static const statusInterested = Color(0xFFF59E0B);
  static const statusVetting = Color(0xFF8B5CF6);
  static const statusBidSent = Color(0xFF14B8A6);
  static const statusApproved = Color(0xFF16A34A);
  static const statusRejected = Color(0xFFDC2626);
}

/// ─── Typography ──────────────────────────────────────────────────────────────
abstract class AppText {
  static const display = TextStyle(
    fontSize: 32,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.8,
    color: AppColors.textPrimary,
  );
  static const h1 = TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.4,
    color: AppColors.textPrimary,
  );
  static const h2 = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.2,
    color: AppColors.textPrimary,
  );
  static const h3 = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );
  static const body = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: AppColors.textPrimary,
  );
  static const bodySmall = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w400,
    color: AppColors.textSecondary,
  );
  static const label = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.4,
    color: AppColors.textSecondary,
  );
  static const mono = TextStyle(
    fontFamily: 'monospace',
    fontSize: 13,
    letterSpacing: 1.0,
    color: AppColors.textPrimary,
  );
}

/// ─── Spacing ─────────────────────────────────────────────────────────────────
abstract class AppSpacing {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 16.0;
  static const lg = 24.0;
  static const xl = 32.0;
  static const xxl = 48.0;
}

/// ─── Animation Durations ─────────────────────────────────────────────────────
abstract class AppDuration {
  static const fast = Duration(milliseconds: 150);
  static const normal = Duration(milliseconds: 250);
  static const slow = Duration(milliseconds: 400);
}

/// ─── Shadows ─────────────────────────────────────────────────────────────────
abstract class AppShadow {
  static const List<BoxShadow> card = [
    BoxShadow(
      color: Color(0x0D000000),
      blurRadius: 10,
      offset: Offset(0, 2),
    ),
    BoxShadow(
      color: Color(0x08000000),
      blurRadius: 4,
      offset: Offset(0, 1),
    ),
  ];

  static const List<BoxShadow> cardHover = [
    BoxShadow(
      color: Color(0x1A000000),
      blurRadius: 20,
      offset: Offset(0, 6),
    ),
    BoxShadow(
      color: Color(0x0A000000),
      blurRadius: 8,
      offset: Offset(0, 2),
    ),
  ];

  static const List<BoxShadow> modal = [
    BoxShadow(
      color: Color(0x1A000000),
      blurRadius: 32,
      offset: Offset(0, 10),
    ),
    BoxShadow(
      color: Color(0x0A000000),
      blurRadius: 8,
      offset: Offset(0, 2),
    ),
  ];
}

/// ─── ThemeData ────────────────────────────────────────────────────────────────
class AppTheme {
  AppTheme._();

  static ThemeData get light {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        brightness: Brightness.light,
      ).copyWith(
        primary: AppColors.primary,
        secondary: AppColors.accent,
        surface: AppColors.surface,
        surfaceContainerHighest: AppColors.background,
        outline: AppColors.border,
      ),
      scaffoldBackgroundColor: AppColors.background,

      // Cards — floating, shadow-only, no border
      cardTheme: CardThemeData(
        elevation: 0,
        color: AppColors.surface,
        shadowColor: const Color(0x12000000),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        margin: EdgeInsets.zero,
      ),

      // AppBar
      appBarTheme: const AppBarTheme(
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        titleTextStyle: TextStyle(
          color: Colors.white,
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
      ),

      // Input fields
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.background,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.error),
        ),
        labelStyle: AppText.bodySmall,
        hintStyle: AppText.bodySmall.copyWith(color: AppColors.textHint),
      ),

      // Buttons
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          side: const BorderSide(color: AppColors.border),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        ),
      ),

      // Chips
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.background,
        labelStyle: AppText.bodySmall,
        side: const BorderSide(color: AppColors.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      ),

      // Divider
      dividerTheme: const DividerThemeData(
        color: AppColors.border,
        thickness: 1,
        space: 1,
      ),

      // Text
      textTheme: const TextTheme(
        headlineLarge: AppText.display,
        headlineMedium: AppText.h1,
        headlineSmall: AppText.h2,
        titleLarge: AppText.h2,
        titleMedium: AppText.h3,
        bodyLarge: AppText.body,
        bodyMedium: AppText.bodySmall,
        labelLarge: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary),
        labelSmall: AppText.label,
      ),

      // Drawer
      drawerTheme: const DrawerThemeData(
        backgroundColor: AppColors.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      ),
    );
  }
}
