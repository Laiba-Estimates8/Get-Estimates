import 'package:app/core/theme/app_colors.dart';
import 'package:app/shared/widgets/app_message_popup.dart';
import 'package:flutter/material.dart';

Future<String?> showBuildBoardNameDialog({
  required BuildContext context,
  required String title,
  required String fieldLabel,
  required String initialValue,
}) {
  return AppMessagePopup.prompt(
    context,
    title: title,
    fieldLabel: fieldLabel,
    initialValue: initialValue,
  );
}

Future<bool?> showBuildBoardDeleteDialog({
  required BuildContext context,
  required String title,
  required String message,
}) {
  return AppMessagePopup.confirm(
    context,
    title: title,
    message: message,
    confirmLabel: 'Delete',
    isDestructive: true,
  );
}

class BuildBoardPopupMenuRow extends StatelessWidget {
  const BuildBoardPopupMenuRow({
    super.key,
    required this.icon,
    required this.label,
    this.isDestructive = false,
  });

  final IconData icon;
  final String label;
  final bool isDestructive;

  @override
  Widget build(BuildContext context) {
    final color = isDestructive
        ? const Color(0xFFE94D55)
        : Theme.of(context).brightness == Brightness.dark
        ? AppColors.darkText
        : AppColors.text;

    return Row(
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(width: 12),
        Text(
          label,
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.w600,
            letterSpacing: 0,
          ),
        ),
      ],
    );
  }
}
