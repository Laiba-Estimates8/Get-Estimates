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
    this.height = 52,
  });

  final T? initialValue;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?>? onChanged;
  final String hintText;
  final String? errorText;
  final double menuMaxHeight;
  final double height;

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
    final values = items.map((item) => item.value).toList();
    final effectiveValue =
        initialValue != null && values.any((value) => value == initialValue)
        ? initialValue
        : null;
    final hasError = errorText != null && errorText!.trim().isNotEmpty;
    DropdownMenuItem<T>? selectedItem;
    if (effectiveValue != null) {
      for (final item in items) {
        if (item.value == effectiveValue) {
          selectedItem = item;
          break;
        }
      }
    }
    final enabled = onChanged != null && items.isNotEmpty;
    final closedTextStyle = TextStyle(
      color: effectiveValue == null ? hintColor : textColor,
      fontSize: 14,
      fontWeight: effectiveValue == null ? FontWeight.w400 : FontWeight.w600,
    );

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
        child: SizedBox(
          height: hasError ? height + 22 : height,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: height,
                decoration: BoxDecoration(
                  color: fillColor,
                  borderRadius: radius,
                  border: Border.all(
                    color: hasError ? const Color(0xFFD13E3E) : borderColor,
                    width: hasError ? 1.2 : 1,
                  ),
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return PopupMenuButton<T>(
                      enabled: enabled,
                      tooltip: '',
                      color: fillColor,
                      surfaceTintColor: Colors.transparent,
                      elevation: 8,
                      constraints: BoxConstraints(
                        minWidth: constraints.maxWidth,
                        maxWidth: constraints.maxWidth,
                        maxHeight: menuMaxHeight,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(color: borderColor),
                      ),
                      position: PopupMenuPosition.under,
                      offset: const Offset(0, 4),
                      onSelected: onChanged,
                      itemBuilder: (context) {
                        return items
                            .map(
                              (item) => PopupMenuItem<T>(
                                value: item.value,
                                child: DefaultTextStyle.merge(
                                  style: TextStyle(
                                    color: textColor,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  child: item.child,
                                ),
                              ),
                            )
                            .toList();
                      },
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 4, 0),
                        child: Row(
                          children: [
                            Expanded(
                              child: SizedBox(
                                height: height,
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: ClipRect(
                                    child: DefaultTextStyle.merge(
                                      style: closedTextStyle,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      child:
                                          selectedItem?.child ??
                                          Text(
                                            hintText,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Container(
                              width: 30,
                              height: 30,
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
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              if (hasError) ...[
                const SizedBox(height: 4),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    errorText!.trim(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFFD13E3E),
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
