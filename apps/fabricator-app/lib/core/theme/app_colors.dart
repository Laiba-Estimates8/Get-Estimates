import 'package:flutter/material.dart';

class AppColors {
  static const primary = Color(0xFF1E6F9F);
  static const primaryDark = Color(0xFF155378);
  // Primary green used across selected cards/buttons.
  static const primaryGrStart = Color(0xFF4F9672);
  static const primaryGrEnd = Color(0xFF3F7F62);
  static const LinearGradient primaryGrGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [primaryGrStart, primaryGrEnd],
    stops: [0.0, 1.0],
  );
  static const background = Color(0xFFF4F8FB);
  static const surface = Color(0xFFFFFFFF);
  // Premium dark-mode system for the full Fabricator app.
  // Background stays slightly darker than the standard card tone so every card
  // remains clearly visible without falling back to pure black.
  static const darkBackground = Color(0xFF202422);
  static const darkSurface = Color(0xFF3B3C3A);
  static const darkSurfaceElevated = Color(0xFF323331);
  static const text = Color(0xFF16222A);
  static const darkText = Color(0xFFF5F7F3);
  static const mutedText = Color(0xFF5F7380);
  static const darkMutedText = Color(0xFFC4C8C1);
  static const border = Color(0xFFDCE7EE);
  static const darkBorder = Color(0xFF4A4B48);
  static const success = Color(0xFF2E7D63);

  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static Color pageBackground(BuildContext context) =>
      isDark(context) ? darkBackground : const Color(0xFFF0F5F3);

  static Color pageBackgroundAlt(BuildContext context) =>
      isDark(context) ? darkBackground : const Color(0xFFF2F4F3);

  static Color surfaceFor(BuildContext context) =>
      isDark(context) ? darkSurface : Colors.white;

  static Color elevatedSurfaceFor(BuildContext context) =>
      isDark(context) ? darkSurfaceElevated : const Color(0xFFF0F5F3);

  static Color softSurfaceFor(BuildContext context) =>
      isDark(context) ? const Color(0xFF2C2D2B) : const Color(0xFFE8E8E8);

  static Color textFor(BuildContext context) =>
      isDark(context) ? darkText : text;

  static Color mutedFor(BuildContext context) =>
      isDark(context) ? darkMutedText : mutedText;

  static Color borderFor(BuildContext context) =>
      isDark(context) ? darkBorder : border;
}
