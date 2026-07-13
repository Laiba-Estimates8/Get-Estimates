import 'package:app/core/theme/app_colors.dart';
import 'package:flutter/material.dart';

enum AppStatusSnackBarType { success, warning, error }

abstract final class AppStatusSnackBar {
  static void show(
    BuildContext context, {
    required String message,
    AppStatusSnackBarType type = AppStatusSnackBarType.success,
  }) {
    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(_iconFor(type), color: Colors.white, size: 18),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    height: 1.25,
                  ),
                ),
              ),
            ],
          ),
          behavior: SnackBarBehavior.floating,
          backgroundColor: _backgroundFor(type),
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 20),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          duration: const Duration(milliseconds: 2200),
        ),
      );
  }

  static void showLoading(BuildContext context, {required String message}) {
    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(days: 1),
          content: Row(
            children: [
              const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    height: 1.25,
                  ),
                ),
              ),
            ],
          ),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.primaryGrEnd,
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 20),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      );
  }

  static void dismiss(BuildContext context) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
  }

  static Color _backgroundFor(AppStatusSnackBarType type) {
    switch (type) {
      case AppStatusSnackBarType.success:
        return AppColors.primaryGrStart;
      case AppStatusSnackBarType.warning:
        return const Color(0xFFD29A16);
      case AppStatusSnackBarType.error:
        return const Color(0xFFC44747);
    }
  }

  static IconData _iconFor(AppStatusSnackBarType type) {
    switch (type) {
      case AppStatusSnackBarType.success:
        return Icons.check_circle_rounded;
      case AppStatusSnackBarType.warning:
        return Icons.warning_amber_rounded;
      case AppStatusSnackBarType.error:
        return Icons.error_rounded;
    }
  }
}
