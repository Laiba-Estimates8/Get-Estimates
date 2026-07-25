import 'package:app/core/theme/app_colors.dart';
import 'package:flutter/material.dart';

class HomeownerDropdownField<T> extends StatelessWidget {
  const HomeownerDropdownField({
    super.key,
    required this.initialValue,
    required this.items,
    required this.onChanged,
    required this.hintText,
    this.errorText,
    this.menuMaxHeight = 260,
  });

  final T? initialValue;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?>? onChanged;
  final String hintText;
  final String? errorText;
  final double menuMaxHeight;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final borderColor = isDark ? AppColors.darkBorder : const Color(0xFFDDE9E3);
    final fillColor = isDark ? AppColors.darkSurface : Colors.white;
    final textColor = isDark ? AppColors.darkText : const Color(0xFF1F1F39);
    final hintColor = isDark
        ? AppColors.darkMutedText
        : const Color(0xFF9CA3AF);
    final radius = BorderRadius.circular(14);

    return Theme(
      data: Theme.of(context).copyWith(
        canvasColor: fillColor,
        highlightColor: isDark
            ? AppColors.darkSurfaceElevated
            : const Color(0xFFEFF4F1),
        splashColor: Colors.transparent,
        hoverColor: isDark
            ? AppColors.darkSurfaceElevated
            : const Color(0xFFF5F7F6),
        focusColor: isDark
            ? AppColors.darkSurfaceElevated
            : const Color(0xFFEFF4F1),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: [
            BoxShadow(
              color: const Color(
                0xFF4C8F70,
              ).withValues(alpha: isDark ? 0.10 : 0.06),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 49),
          child: DropdownButtonFormField<T>(
            initialValue: initialValue,
            isExpanded: true,
            isDense: true,
            menuMaxHeight: menuMaxHeight,
            borderRadius: BorderRadius.circular(12),
            dropdownColor: fillColor,
            hint: Text(
              hintText,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: hintColor,
                fontSize: 14,
                fontWeight: FontWeight.w400,
              ),
            ),
            icon: Container(
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                color: isDark
                    ? AppColors.darkSurfaceElevated
                    : const Color(0xFFEAF5F0),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.keyboard_arrow_down_rounded,
                color: Color(0xFF4C8F70),
                size: 18,
              ),
            ),
            style: TextStyle(
              color: textColor,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
            decoration: InputDecoration(
              errorText: errorText,
              isDense: true,
              filled: true,
              fillColor: fillColor,
              contentPadding: const EdgeInsets.fromLTRB(16, 0, 10, 0),
              border: OutlineInputBorder(
                borderRadius: radius,
                borderSide: BorderSide(color: borderColor),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: radius,
                borderSide: BorderSide(color: borderColor),
              ),
              disabledBorder: OutlineInputBorder(
                borderRadius: radius,
                borderSide: BorderSide(color: borderColor),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: radius,
                borderSide: const BorderSide(
                  color: Color(0xFF4C8F70),
                  width: 1.4,
                ),
              ),
              errorBorder: OutlineInputBorder(
                borderRadius: radius,
                borderSide: const BorderSide(color: Color(0xFFD13E3E)),
              ),
              focusedErrorBorder: OutlineInputBorder(
                borderRadius: radius,
                borderSide: const BorderSide(
                  color: Color(0xFFD13E3E),
                  width: 1.4,
                ),
              ),
            ),
            items: items,
            onChanged: onChanged,
          ),
        ),
      ),
    );
  }
}
