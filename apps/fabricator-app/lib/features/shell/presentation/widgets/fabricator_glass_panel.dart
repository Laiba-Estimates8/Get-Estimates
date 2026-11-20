import 'dart:ui' as ui;

import 'package:app/core/theme/app_colors.dart';
import 'package:flutter/material.dart';

enum FabricatorGlassTone { surface, deep, green }

/// Home-only glass treatment. Blur is opt-in and bounded to the panel; repeated
/// list cards use the same layered finish without additional backdrop passes.
class FabricatorGlassPanel extends StatelessWidget {
  const FabricatorGlassPanel({
    super.key,
    required this.child,
    this.padding = EdgeInsets.zero,
    this.radius = 20,
    this.tone = FabricatorGlassTone.surface,
    this.blur = false,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final FabricatorGlassTone tone;
  final bool blur;

  @override
  Widget build(BuildContext context) {
    final highContrast = MediaQuery.highContrastOf(context);
    final dark = AppColors.isDark(context);
    final deep = tone != FabricatorGlassTone.surface;
    final base = switch (tone) {
      FabricatorGlassTone.surface => AppColors.surfaceFor(context),
      FabricatorGlassTone.deep => AppColors.darkBackground,
      FabricatorGlassTone.green =>
        dark ? AppColors.darkSurfaceElevated : AppColors.primaryGrEnd,
    };
    final tint = Color.alphaBlend(
      AppColors.primaryGrStart.withValues(alpha: deep ? .20 : .07),
      base,
    );
    final edge = highContrast
        ? AppColors.borderFor(context)
        : Colors.white.withValues(alpha: deep || dark ? .22 : .92);
    final content = DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: highContrast
              ? [base, base]
              : [
                  tint.withValues(alpha: deep ? .96 : .88),
                  base.withValues(alpha: deep ? .91 : .62),
                  tint.withValues(alpha: deep ? .96 : .80),
                ],
          stops: highContrast ? null : const [0, .55, 1],
        ),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: edge, width: 1),
      ),
      child: Material(
        color: Colors.transparent,
        child: Padding(padding: padding, child: child),
      ),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryGrEnd.withValues(alpha: dark ? .08 : .09),
            blurRadius: 22,
            offset: const Offset(0, 9),
          ),
          BoxShadow(
            color: Colors.white.withValues(alpha: dark ? .025 : .32),
            blurRadius: 1,
            offset: const Offset(-1, -1),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: blur && !highContrast && !MediaQuery.disableAnimationsOf(context)
            ? BackdropFilter(
                filter: ui.ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                child: content,
              )
            : content,
      ),
    );
  }
}

class FabricatorGlassBackdrop extends StatelessWidget {
  const FabricatorGlassBackdrop({super.key});
  @override
  Widget build(BuildContext context) {
    final dark = AppColors.isDark(context);
    return IgnorePointer(
      child: RepaintBoundary(
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(color: AppColors.pageBackgroundAlt(context)),
            Positioned(
              top: -100,
              right: -110,
              child: _LightPool(size: 440, alpha: dark ? .18 : .22),
            ),
            Positioned(
              top: 270,
              left: -180,
              child: _LightPool(size: 400, alpha: dark ? .12 : .14),
            ),
            Positioned(
              bottom: -150,
              right: -100,
              child: _LightPool(size: 430, alpha: dark ? .12 : .18),
            ),
          ],
        ),
      ),
    );
  }
}

class _LightPool extends StatelessWidget {
  const _LightPool({required this.size, required this.alpha});
  final double size, alpha;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            AppColors.primaryGrStart.withValues(alpha: alpha),
            AppColors.primaryGrStart.withValues(alpha: 0),
          ],
        ),
      ),
    ),
  );
}
