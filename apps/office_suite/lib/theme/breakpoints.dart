import 'package:flutter/material.dart';

enum ScreenTier { compact, medium, expanded }

class AppBreakpoints {
  AppBreakpoints._();

  static const double compactMax = 599;
  static const double mediumMax = 1023;

  static ScreenTier fromWidth(double width) {
    if (width <= compactMax) return ScreenTier.compact;
    if (width <= mediumMax) return ScreenTier.medium;
    return ScreenTier.expanded;
  }

  static ScreenTier of(BuildContext context) =>
      fromWidth(MediaQuery.of(context).size.width);

  static bool isCompact(BuildContext context) =>
      of(context) == ScreenTier.compact;
  static bool isMedium(BuildContext context) =>
      of(context) == ScreenTier.medium;
  static bool isExpanded(BuildContext context) =>
      of(context) == ScreenTier.expanded;
}

double adaptivePagePadding(BuildContext context) {
  switch (AppBreakpoints.of(context)) {
    case ScreenTier.compact:
      return 12;
    case ScreenTier.medium:
      return 16;
    case ScreenTier.expanded:
      return 24;
  }
}

int adaptiveColumns(
  BuildContext context, {
  required int compact,
  required int medium,
  required int expanded,
}) {
  switch (AppBreakpoints.of(context)) {
    case ScreenTier.compact:
      return compact;
    case ScreenTier.medium:
      return medium;
    case ScreenTier.expanded:
      return expanded;
  }
}
