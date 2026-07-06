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

  /// “Estimated” pill on window estimate summary (sage on top of primary green card).
  static const windowEstimateEstimatedPill = Color(0xFF81A690);

  /// Same as the home tab ([HomeOwnerInterfacePage]) so pushed routes and the
  /// system window do not show a bluer / greyer band than the dashboard.
  static const background = Color(0xFFF2F4F3);
  static const surface = Color(0xFFFFFFFF);
  static const text = Color(0xFF16222A);
  static const mutedText = Color(0xFF5F7380);
  static const border = Color(0xFFDCE7EE);
  static const success = Color(0xFF2E7D63);
  static const darkBackground = Color(0xFF000000);
  static const darkSurface = Color(0xFF3C3C3C);
  static const darkSurfaceElevated = Color(0xFF3C3C3C);
  static const darkText = Color(0xFFF4F7F5);
  static const darkMutedText = Color(0xFFB7C8BF);
  static const darkBorder = Color(0xFF4A4A4A);

  /// Green “Estimated Price” / primary summary panels (main gate, grills, etc.).
  static const List<BoxShadow> summaryPrimaryCardShadow = [
    BoxShadow(
      color: Color(0x2E000000),
      offset: Offset(0, 10),
      blurRadius: 28,
      spreadRadius: -4,
    ),
  ];

  /// Bordered preview / image containers on summary flows.
  static const List<BoxShadow> summaryPreviewCardShadow = [
    BoxShadow(
      color: Color(0x22000000),
      offset: Offset(0, 6),
      blurRadius: 18,
      spreadRadius: -2,
    ),
  ];
}
