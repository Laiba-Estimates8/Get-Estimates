import 'dart:math' as math;

import 'package:app/core/home_owner/embedded_svg_picture.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/presentation/widgets/home_owner_mint_sheet_layout.dart';
import 'package:app/shared/presentation/responsive_page.dart';
import 'package:flutter/material.dart';

Color _mintTileIconTintFor(BuildContext context, {required bool selected}) {
  if (selected) return Colors.white;
  return HomeOwnerMintSheetColors.isDark(context)
      ? AppColors.darkText
      : Colors.black;
}

/// Renders a category SVG the same way as [HomeOwnerLetsCalculateDoorsGatePage].
Widget homeOwnerMintTileEmbeddedSvg({
  required String asset,
  required double side,
  required bool selected,
  required bool preserveSvgColors,
  required IconData fallbackIcon,
}) {
  String? bucketAPngForSvg(String svgAsset) {
    const names = <String>{
      'home_owner_doors_gate_category_icon.svg',
      'home_owner_windows_icon.svg',
      'home_owner_safety_grills_icon.svg',
      'home_owner_wardrobes_panels_icon.svg',
      'home_owner_space_designer_icon.svg',
      'home_owner_ceilings_icon.svg',
    };
    final slash = svgAsset.lastIndexOf('/');
    final file = slash >= 0 ? svgAsset.substring(slash + 1) : svgAsset;
    if (!names.contains(file)) return null;
    if (preserveSvgColors) {
      return svgAsset.replaceFirst('.svg', '@3x.png');
    }
    return selected
        ? svgAsset.replaceFirst('.svg', '_tinted_white@3x.png')
        : svgAsset.replaceFirst('.svg', '_tinted_black@3x.png');
  }

  return Builder(
    builder: (context) {
      final iconTint = _mintTileIconTintFor(context, selected: selected);
      final pngAsset = bucketAPngForSvg(asset);
      final iconPx = (side * MediaQuery.devicePixelRatioOf(context))
          .round()
          .clamp(64, 768);
      if (pngAsset != null) {
        return RepaintBoundary(
          child: Image.asset(
            pngAsset,
            width: side,
            height: side,
            fit: BoxFit.contain,
            filterQuality: FilterQuality.low,
            cacheWidth: iconPx,
            cacheHeight: iconPx,
            color: null,
            colorBlendMode: null,
            errorBuilder: (context, error, stackTrace) {
              return EmbeddedSvgPicture.asset(
                asset,
                width: side,
                height: side,
                fit: BoxFit.contain,
                colorFilter: preserveSvgColors
                    ? null
                    : ColorFilter.mode(iconTint, BlendMode.srcIn),
                placeholderBuilder: (context) =>
                    SizedBox(width: side, height: side),
              );
            },
          ),
        );
      }
      return RepaintBoundary(
        child: EmbeddedSvgPicture.asset(
          asset,
          width: side,
          height: side,
          fit: BoxFit.contain,
          colorFilter: preserveSvgColors
              ? null
              : ColorFilter.mode(iconTint, BlendMode.srcIn),
          placeholderBuilder: (context) => SizedBox(width: side, height: side),
        ),
      );
    },
  );
}

typedef HomeOwnerAbstractMintIconBuilder =
    Widget Function(
      BuildContext context, {
      required double side,
      required bool selected,
      required double maxSide,
    });

/// Soft abstract background: drifting gradients + waves (driven by [animation]).
class HomeOwnerAbstractAnimatedTileBackground extends StatelessWidget {
  const HomeOwnerAbstractAnimatedTileBackground({
    super.key,
    required this.animation,
    required this.phase,
  });

  final Animation<double> animation;
  final double phase;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: animation,
        builder: (context, child) {
          return CustomPaint(
            painter: HomeOwnerAbstractTilePainter(
              anim: animation.value,
              phase: phase,
              dark: HomeOwnerMintSheetColors.isDark(context),
            ),
            child: const SizedBox.expand(),
          );
        },
      ),
    );
  }
}

class HomeOwnerAbstractTilePainter extends CustomPainter {
  HomeOwnerAbstractTilePainter({
    required this.anim,
    required this.phase,
    required this.dark,
  });

  final double anim;
  final double phase;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final u = anim * 2 * math.pi;
    final begin = Alignment(
      -0.85 + 0.25 * math.sin(u + phase),
      -0.9 + 0.2 * math.cos(u + phase * 0.7),
    );
    final end = Alignment(
      0.9 + 0.15 * math.sin(2 * u + phase + 1),
      0.85 + 0.18 * math.cos(2 * u + phase),
    );
    final bg = Paint()
      ..shader = LinearGradient(
        begin: begin,
        end: end,
        colors: dark
            ? const [
                Color(0xFF24362E),
                Color(0xFF203128),
                Color(0xFF1B2A23),
                Color(0xFF273B31),
              ]
            : const [
                Color(0xFFF4F9F7),
                Color(0xFFF0F5F3),
                Color(0xFFE9F1ED),
                Color(0xFFEDF4F1),
              ],
        stops: const [0.0, 0.35, 0.65, 1.0],
      ).createShader(rect);
    canvas.drawRect(rect, bg);

    void blob(Offset c, double radiusFrac, Color core) {
      final r = size.shortestSide * radiusFrac;
      final shader = RadialGradient(
        colors: [
          core.withValues(alpha: 0.42),
          core.withValues(alpha: 0.14),
          core.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.5, 1.0],
      ).createShader(Rect.fromCircle(center: c, radius: r));
      canvas.drawCircle(c, r, Paint()..shader = shader);
    }

    blob(
      Offset(
        size.width * (0.28 + 0.14 * math.sin(u + phase)),
        size.height * (0.22 + 0.1 * math.cos(2 * u + phase)),
      ),
      0.48,
      dark ? const Color(0xFF5E8F7B) : const Color(0xFFB8D4C9),
    );
    blob(
      Offset(
        size.width * (0.74 + 0.12 * math.sin(2 * u + phase + 1.2)),
        size.height * (0.62 + 0.11 * math.cos(u + phase)),
      ),
      0.52,
      dark ? const Color(0xFF527F6D) : const Color(0xFFA8C9BD),
    );
    blob(
      Offset(
        size.width * (0.48 + 0.16 * math.sin(3 * u + phase + 2.1)),
        size.height * (0.48 + 0.09 * math.sin(2 * u + phase)),
      ),
      0.4,
      dark ? const Color(0xFF6A9482) : const Color(0xFFC8DDD4),
    );

    final wave = Path();
    final baseY = size.height * 0.42;
    wave.moveTo(0, baseY);
    for (var x = 0.0; x <= size.width; x += 3) {
      wave.lineTo(x, baseY + math.sin(u + x / 48) * (size.height * 0.028));
    }
    wave.lineTo(size.width, size.height);
    wave.lineTo(0, size.height);
    wave.close();
    canvas.drawPath(
      wave,
      Paint()
        ..color = (dark ? AppColors.darkText : Colors.white).withValues(
          alpha: dark ? 0.08 : 0.18,
        ),
    );
  }

  @override
  bool shouldRepaint(covariant HomeOwnerAbstractTilePainter oldDelegate) {
    return oldDelegate.anim != anim ||
        oldDelegate.phase != phase ||
        oldDelegate.dark != dark;
  }
}

/// Large rounded tile: animated mint abstract background + selection gradient + icon/label.
/// Used by Doors & Gate, Railings & Grills, and Wardrobe & Panels.
class HomeOwnerAbstractMintOptionCard extends StatelessWidget {
  const HomeOwnerAbstractMintOptionCard({
    super.key,
    required this.data,
    required this.designWidth,
    required this.designHeight,
    required this.backgroundAnimation,
    required this.tileIndex,
    required this.selected,
    required this.onTap,
    required this.label,
    required this.iconBuilder,
    this.iconOffset = Offset.zero,

    /// >1.0 enlarges artwork when the SVG’s viewBox has lots of padding (e.g. wide or narrow compositions).
    this.iconScale = 1.0,

    /// When true the card fills the width given by its parent (e.g. an
    /// [Expanded] inside a tablet [Row]) instead of clamping to a centered
    /// fraction of the screen width.
    this.inRow = false,
  });

  final ResponsivePageData data;
  final double designWidth;
  final double designHeight;
  final Animation<double> backgroundAnimation;
  final int tileIndex;
  final bool selected;
  final VoidCallback onTap;
  final String label;
  final HomeOwnerAbstractMintIconBuilder iconBuilder;
  final Offset iconOffset;
  final double iconScale;
  final bool inRow;

  @override
  Widget build(BuildContext context) {
    final radius = data.sr(22);
    final dark = HomeOwnerMintSheetColors.isDark(context);
    final unselectedLabelColor = dark
        ? AppColors.darkText
        : const Color(0xFF3D342B);
    final isTablet = data.width >= 700;
    final cardWidth = inRow
        ? double.infinity
        : isTablet
        ? (data.width * 0.58).clamp(320.0, 560.0)
        : double.infinity;
    final effectiveIconScale = isTablet ? iconScale * 0.9 : iconScale;
    return Align(
      alignment: Alignment.center,
      child: SizedBox(
        width: cardWidth,
        child: AspectRatio(
          aspectRatio: designWidth / designHeight,
          child: Material(
            color: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(radius),
              side: BorderSide(
                color: selected
                    ? Colors.white
                    : HomeOwnerMintSheetColors.innerCardBorderOf(context),
                width: selected ? 2 : 1,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(radius),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Positioned.fill(
                    child: HomeOwnerAbstractAnimatedTileBackground(
                      animation: backgroundAnimation,
                      phase: tileIndex * 2 * math.pi / 3,
                    ),
                  ),
                  if (selected)
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: AppColors.primaryGrGradient,
                        ),
                      ),
                    ),
                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: isTablet ? data.sx(12) : data.sx(14),
                      vertical: isTablet ? data.sy(6) : data.sy(8),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Center(
                            child: LayoutBuilder(
                              builder: (context, c) {
                                final maxSide = isTablet
                                    ? data.sr(180).clamp(132.0, 190.0)
                                    : data.sr(220).clamp(175.0, 248.0);
                                final side =
                                    (c.maxHeight * (isTablet ? 0.84 : 0.94))
                                        .clamp(isTablet ? 72.0 : 88.0, maxSide);
                                final built = iconBuilder(
                                  context,
                                  side: side,
                                  selected: selected,
                                  maxSide: maxSide,
                                );
                                return Transform.translate(
                                  offset: iconOffset,
                                  child: Transform.scale(
                                    scale: effectiveIconScale,
                                    alignment: Alignment.center,
                                    child: Center(
                                      child: SizedBox.square(
                                        dimension: side,
                                        child: FittedBox(
                                          fit: BoxFit.contain,
                                          child: SizedBox.square(
                                            dimension: side,
                                            child: built,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                        Text(
                          label,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight: FontWeight.w500,
                            fontSize: isTablet
                                ? data.sp(13).clamp(12.0, 13.0)
                                : data.sp(14).clamp(12.0, 14.0),
                            color: selected
                                ? const Color(0xFFE6E6E6)
                                : unselectedLabelColor,
                            shadows: selected
                                ? null
                                : [
                                    Shadow(
                                      color:
                                          (dark
                                                  ? Colors.black
                                                  : const Color(0x1A000000))
                                              .withValues(
                                                alpha: dark ? 0.28 : 0.10,
                                              ),
                                      blurRadius: 2,
                                      offset: Offset(0, 0.5),
                                    ),
                                  ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
