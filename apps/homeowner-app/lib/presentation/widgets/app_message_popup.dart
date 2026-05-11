import 'dart:ui';

import 'package:app/core/theme/app_colors.dart';
import 'package:flutter/material.dart';

/// Centered info / feedback dialog: full-screen blurred dimmed backdrop and a
/// white card. Use instead of [SnackBar] for short user messages app-wide.
abstract final class AppMessagePopup {
  /// Shows above the whole app (root navigator). Tap outside or [actionLabel] dismisses.
  static Future<void> show(
    BuildContext context, {
    required String message,
    String? title,
    String actionLabel = 'OK',
    bool isError = false,
  }) {
    return showDialog<void>(
      context: context,
      useRootNavigator: true,
      barrierDismissible: true,
      barrierColor: Colors.transparent,
      builder: (ctx) => _MessagePopupDialog(
        title: title,
        message: message,
        actionLabel: actionLabel,
        isError: isError,
      ),
    );
  }

  /// Same copy as [show], but slides up from the bottom (modal bottom sheet).
  static Future<void> showFromBottom(
    BuildContext context, {
    required String message,
    String? title,
    String actionLabel = 'OK',
    bool isError = false,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      showDragHandle: true,
      builder: (ctx) {
        final bottomInset = MediaQuery.viewInsetsOf(ctx).bottom;
        final safeBottom = MediaQuery.paddingOf(ctx).bottom;
        return Padding(
          padding: EdgeInsets.only(bottom: bottomInset),
          child: DecoratedBox(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              boxShadow: [
                BoxShadow(
                  color: Color(0x40000000),
                  blurRadius: 32,
                  offset: Offset(0, -8),
                ),
              ],
            ),
            child: Padding(
              padding: EdgeInsets.fromLTRB(22, 8, 22, 16 + safeBottom),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (isError) ...[
                    Icon(
                      Icons.error_outline_rounded,
                      size: 40,
                      color: Colors.red.shade700,
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (title != null && title.isNotEmpty) ...[
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: isError ? Colors.red.shade800 : AppColors.text,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: isError ? const Color(0xFF5C2B2B) : AppColors.text,
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () => Navigator.of(ctx).maybePop(),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primaryGrStart,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(actionLabel),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _MessagePopupDialog extends StatelessWidget {
  const _MessagePopupDialog({
    required this.message,
    this.title,
    required this.actionLabel,
    required this.isError,
  });

  final String message;
  final String? title;
  final String actionLabel;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => Navigator.of(context).maybePop(),
              child: ClipRect(
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                  child: ColoredBox(
                    color: Colors.black.withValues(alpha: 0.32),
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 340),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x40000000),
                      blurRadius: 32,
                      offset: Offset(0, 12),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(22, 22, 22, 16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (isError) ...[
                        Icon(
                          Icons.error_outline_rounded,
                          size: 40,
                          color: Colors.red.shade700,
                        ),
                        const SizedBox(height: 12),
                      ],
                      if (title != null && title!.isNotEmpty) ...[
                        Text(
                          title!,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: isError
                                ? Colors.red.shade800
                                : AppColors.text,
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            height: 1.25,
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxHeight: MediaQuery.sizeOf(context).height * 0.45,
                        ),
                        child: SingleChildScrollView(
                          child: Text(
                            message,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: isError
                                  ? const Color(0xFF5C2B2B)
                                  : AppColors.text,
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: () => Navigator.of(context).maybePop(),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.primaryGrStart,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Text(actionLabel),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
