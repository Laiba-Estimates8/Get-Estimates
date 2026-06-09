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
  static const darkBackground = Color(0xFF0E1512);
  static const darkSurface = Color(0xFF111916);
  static const darkSurfaceElevated = Color(0xFF18231E);
  static const text = Color(0xFF16222A);
  static const darkText = Color(0xFFF2F7F4);
  static const mutedText = Color(0xFF5F7380);
  static const darkMutedText = Color(0xFF95A39D);
  static const border = Color(0xFFDCE7EE);
  static const darkBorder = Color(0xFF2A3932);
  static const success = Color(0xFF2E7D63);
}
