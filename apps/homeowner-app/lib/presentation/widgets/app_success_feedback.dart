import 'dart:ui';

import 'package:app/core/theme/app_colors.dart';
import 'package:flutter/material.dart';

/// Centered success overlay: blurred dimmed backdrop, animated checkmark, message,
/// then auto-dismiss. Prefer this over [SnackBar] for positive confirmations.
abstract final class AppSuccessFeedback {
  static const Duration _autoDismiss = Duration(milliseconds: 2400);

  /// Shows the overlay above the whole app (root navigator). Completes when dismissed.
  static Future<void> show(BuildContext context, String message) {
    return showDialog<void>(
      context: context,
      useRootNavigator: true,
      barrierDismissible: true,
      barrierColor: Colors.transparent,
      builder: (ctx) => _SuccessFeedbackDialog(message: message),
    );
  }
}

class _SuccessFeedbackDialog extends StatefulWidget {
  const _SuccessFeedbackDialog({required this.message});

  final String message;

  @override
  State<_SuccessFeedbackDialog> createState() => _SuccessFeedbackDialogState();
}

class _SuccessFeedbackDialogState extends State<_SuccessFeedbackDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 720),
  );
  late final Animation<double> _fade = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0, 0.45, curve: Curves.easeOut),
  );
  late final Animation<double> _scale = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.08, 1, curve: Curves.elasticOut),
  );

  @override
  void initState() {
    super.initState();
    _controller.forward();
    Future<void>.delayed(AppSuccessFeedback._autoDismiss, () {
      if (!mounted) return;
      Navigator.of(context).maybePop();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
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
                  child: AnimatedBuilder(
                    animation: _fade,
                    builder: (context, _) {
                      return ColoredBox(
                        color: Colors.black.withValues(alpha: 0.32 * _fade.value),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
          FadeTransition(
            opacity: _fade,
            child: ScaleTransition(
              scale: _scale,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 300),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF3C3C3C) : Colors.white,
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
                    padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        DecoratedBox(
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: AppColors.primaryGrGradient,
                          ),
                          child: const Padding(
                            padding: EdgeInsets.all(14),
                            child: Icon(
                              Icons.check_rounded,
                              color: Colors.white,
                              size: 36,
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          widget.message,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: isDark ? Colors.white : AppColors.text,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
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
