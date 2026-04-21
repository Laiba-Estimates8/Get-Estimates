import 'dart:math' as math;

import 'package:app/app/router/app_router.dart';
import 'package:app/core/home_owner/embedded_svg_picture.dart';
import 'package:app/core/home_owner/home_owner_category_map.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/presentation/widgets/home_owner_mint_sheet_layout.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:flutter/material.dart';

/// Tile base (user request #f0f53 → app mint `#F0F5F3`).
const Color _kDoorsGateTileBase = Color(0xFFF0F5F3);

/// Soft abstract background: drifting gradients + waves (driven by [animation]).
class _AbstractAnimatedTileBackground extends StatelessWidget {
  const _AbstractAnimatedTileBackground({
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
            painter: _AbstractTilePainter(
              anim: animation.value,
              phase: phase,
            ),
            child: const SizedBox.expand(),
          );
        },
      ),
    );
  }
}

class _AbstractTilePainter extends CustomPainter {
  _AbstractTilePainter({required this.anim, required this.phase});

  /// 0..1 from [AnimationController]; one loop = one full cycle with no seam.
  final double anim;
  final double phase;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    // Integer harmonics of u only so f(0)==f(2π) when [anim] resets 0→0.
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
        colors: const [
          Color(0xFFF4F9F7),
          _kDoorsGateTileBase,
          Color(0xFFE9F1ED),
          Color(0xFFEDF4F1),
        ],
        stops: const [0.0, 0.35, 0.65, 1.0],
      ).createShader(rect);
    canvas.drawRect(rect, bg);

    void blob(
      Offset c,
      double radiusFrac,
      Color core,
    ) {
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
      const Color(0xFFB8D4C9),
    );
    blob(
      Offset(
        size.width * (0.74 + 0.12 * math.sin(2 * u + phase + 1.2)),
        size.height * (0.62 + 0.11 * math.cos(u + phase)),
      ),
      0.52,
      const Color(0xFFA8C9BD),
    );
    blob(
      Offset(
        size.width * (0.48 + 0.16 * math.sin(3 * u + phase + 2.1)),
        size.height * (0.48 + 0.09 * math.sin(2 * u + phase)),
      ),
      0.4,
      const Color(0xFFC8DDD4),
    );

    final wave = Path();
    final baseY = size.height * 0.42;
    wave.moveTo(0, baseY);
    for (var x = 0.0; x <= size.width; x += 3) {
      wave.lineTo(
        x,
        baseY +
            math.sin(u + x / 48) * (size.height * 0.028),
      );
    }
    wave.lineTo(size.width, size.height);
    wave.lineTo(0, size.height);
    wave.close();
    canvas.drawPath(
      wave,
      Paint()..color = Colors.white.withValues(alpha: 0.18),
    );
  }

  @override
  bool shouldRepaint(covariant _AbstractTilePainter oldDelegate) {
    return oldDelegate.anim != anim || oldDelegate.phase != phase;
  }
}

Widget _doorsGateTileSvg({
  required String asset,
  required double side,
  required bool selected,
  required bool preserveSvgColors,
  required IconData fallbackIcon,
}) {
  if (preserveSvgColors) {
    return EmbeddedSvgPicture.asset(
      asset,
      fit: BoxFit.contain,
      placeholderBuilder: (context) => Center(
        child: Icon(
          fallbackIcon,
          color: Colors.white.withValues(alpha: 0.85),
          size: side * 0.45,
        ),
      ),
    );
  }
  return EmbeddedSvgPicture.asset(
    asset,
    fit: BoxFit.contain,
    colorFilter: ColorFilter.mode(
      selected ? Colors.white : Colors.black,
      BlendMode.srcIn,
    ),
    placeholderBuilder: (context) => Center(
      child: Icon(
        fallbackIcon,
        color: selected ? Colors.white : Colors.black,
        size: side * 0.72,
      ),
    ),
  );
}

class HomeOwnerLetsCalculateDoorsGatePage extends StatefulWidget {
  const HomeOwnerLetsCalculateDoorsGatePage({super.key});

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  @override
  State<HomeOwnerLetsCalculateDoorsGatePage> createState() =>
      _HomeOwnerLetsCalculateDoorsGatePageState();
}

class _HomeOwnerLetsCalculateDoorsGatePageState
    extends State<HomeOwnerLetsCalculateDoorsGatePage>
    with SingleTickerProviderStateMixin {
  int _selectedIndex = -1;

  late final AnimationController _bgMotion;

  /// Design reference size for each option tile (width × height).
  static const double _buttonDesignWidth = 1200;
  static const double _buttonDesignHeight = 665;

  @override
  void initState() {
    super.initState();
    _bgMotion = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 14),
    )..repeat();
  }

  @override
  void dispose() {
    _bgMotion.dispose();
    super.dispose();
  }

  static final _items = [
    _NeedEstimateItem(
      label: HomeOwnerCategoryMap.mainGate.label,
      svgAsset: HomeOwnerCategoryMap.mainGate.svgAsset!,
      pngAsset: HomeOwnerCategoryMap.mainGate.pngAsset,
      preserveSvgColors: HomeOwnerCategoryMap.mainGate.preserveSvgColors,
      fallbackIcon: Icons.garage_outlined,
      useFallbackOnly: false,
      disableSvgFallback: false,
    ),
    _NeedEstimateItem(
      label: HomeOwnerCategoryMap.entranceDoor.label,
      svgAsset: HomeOwnerCategoryMap.entranceDoor.svgAsset!,
      pngAsset: HomeOwnerCategoryMap.entranceDoor.pngAsset,
      preserveSvgColors: HomeOwnerCategoryMap.entranceDoor.preserveSvgColors,
      fallbackIcon: Icons.door_front_door_outlined,
    ),
    _NeedEstimateItem(
      label: HomeOwnerCategoryMap.roomDoor.label,
      svgAsset: HomeOwnerCategoryMap.roomDoor.svgAsset!,
      pngAsset: HomeOwnerCategoryMap.roomDoor.pngAsset,
      preserveSvgColors: HomeOwnerCategoryMap.roomDoor.preserveSvgColors,
      fallbackIcon: Icons.meeting_room_outlined,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return ResponsivePage(
      designWidth: HomeOwnerLetsCalculateDoorsGatePage._designWidth,
      designHeight: HomeOwnerLetsCalculateDoorsGatePage._designHeight,
      backgroundColor: HomeOwnerMintSheetColors.mintBackground,
      statusBarForegroundColor: Colors.black,
      builder: (context, data) {
        return HomeOwnerMintSheetBody(
          data: data,
          // Match inspiration gallery mint sheet inset.
          sheetHorizontalPadding: 16,
          sheetTopPadding: 16,
          sheetBottomPadding: 20,
          header: HomeOwnerMintMessagesHeaderRow(
            data: data,
            title: 'Doors & Gate',
            onBack: () => Navigator.of(context).maybePop(),
          ),
          sheetChild: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (int i = 0; i < _items.length; i++) ...[
                        _NeedEstimateCard(
                          data: data,
                          designWidth: _buttonDesignWidth,
                          designHeight: _buttonDesignHeight,
                          item: _items[i],
                          selected: i == _selectedIndex,
                          bgAnimation: _bgMotion,
                          tileIndex: i,
                          onTap: () {
                            if (i == 0) {
                              Navigator.of(context).pushNamed(
                                AppRouter.homeOwnerInspirationGallery,
                                arguments: const {
                                  'flowKind': 'mainGate',
                                  'flowLabel': 'Main Gate',
                                  'materialType': 'UPVC',
                                },
                              );
                              return;
                            }
                            if (i == 1) {
                              Navigator.of(context).pushNamed(
                                AppRouter.homeOwnerInspirationGallery,
                                arguments: const {
                                  'flowKind': 'entranceDoor',
                                  'flowLabel': 'Entrance Door',
                                  'materialType': 'UPVC',
                                },
                              );
                              return;
                            }
                            if (i == 2) {
                              Navigator.of(context).pushNamed(
                                AppRouter.homeOwnerInspirationGallery,
                                arguments: const {
                                  'flowKind': 'roomDoor',
                                  'flowLabel': 'Room Door',
                                  'materialType': 'UPVC',
                                },
                              );
                              return;
                            }
                            setState(() => _selectedIndex = i);
                          },
                        ),
                        if (i != _items.length - 1)
                          SizedBox(height: data.sy(14)),
                      ],
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class _NeedEstimateCard extends StatelessWidget {
  const _NeedEstimateCard({
    required this.data,
    required this.designWidth,
    required this.designHeight,
    required this.item,
    required this.selected,
    required this.bgAnimation,
    required this.tileIndex,
    required this.onTap,
  });

  final ResponsivePageData data;
  final double designWidth;
  final double designHeight;
  final _NeedEstimateItem item;
  final bool selected;
  final Animation<double> bgAnimation;
  final int tileIndex;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = data.sr(22);
    return AspectRatio(
      aspectRatio: designWidth / designHeight,
      child: Material(
        color: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
          side: BorderSide(
            color: selected
                ? Colors.white
                : HomeOwnerMintSheetColors.innerCardBorder,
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
                child: _AbstractAnimatedTileBackground(
                  animation: bgAnimation,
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
                  horizontal: data.sx(16),
                  vertical: data.sy(12),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Center(
                        child: LayoutBuilder(
                          builder: (context, c) {
                            final maxSide =
                                data.sr(172).clamp(140.0, 200.0);
                            final side = (c.maxHeight * 0.86)
                                .clamp(72.0, maxSide);
                            final iconChild = item.useFallbackOnly
                                ? Icon(
                                    item.fallbackIcon,
                                    color: selected
                                        ? Colors.white
                                        : Colors.black,
                                    size: side * 0.72,
                                  )
                                : item.pngAsset != null
                                    ? Image.asset(
                                        item.pngAsset!,
                                        fit: BoxFit.contain,
                                        color: item.preserveSvgColors
                                            ? null
                                            : (selected
                                                ? Colors.white
                                                : Colors.black),
                                        colorBlendMode: item.preserveSvgColors
                                            ? null
                                            : BlendMode.srcIn,
                                        errorBuilder:
                                            (context, error, stackTrace) {
                                          if (item.disableSvgFallback) {
                                            return Icon(
                                              item.fallbackIcon,
                                              color: selected
                                                  ? Colors.white
                                                  : Colors.black,
                                              size: side * 0.72,
                                            );
                                          }
                                          return _doorsGateTileSvg(
                                            asset: item.svgAsset,
                                            side: side,
                                            selected: selected,
                                            preserveSvgColors:
                                                item.preserveSvgColors,
                                            fallbackIcon: item.fallbackIcon,
                                          );
                                        },
                                      )
                                    : _doorsGateTileSvg(
                                        asset: item.svgAsset,
                                        side: side,
                                        selected: selected,
                                        preserveSvgColors:
                                            item.preserveSvgColors,
                                        fallbackIcon: item.fallbackIcon,
                                      );
                            return Transform.translate(
                              offset: const Offset(-4, 0),
                              child: SizedBox(
                                width: side,
                                height: side,
                                child: iconChild,
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    Text(
                      item.label,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w500,
                        fontSize: data.sp(14).clamp(12.0, 14.0),
                        color: selected
                            ? const Color(0xFFE6E6E6)
                            : const Color(0xFF3D342B),
                        shadows: selected
                            ? null
                            : const [
                                Shadow(
                                  color: Color(0x1A000000),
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
    );
  }
}

class _NeedEstimateItem {
  const _NeedEstimateItem({
    required this.label,
    required this.svgAsset,
    required this.fallbackIcon,
    this.pngAsset,
    this.preserveSvgColors = false,
    this.useFallbackOnly = false,
    this.disableSvgFallback = false,
  });

  final String label;
  final String svgAsset;
  final IconData fallbackIcon;
  final String? pngAsset;
  final bool preserveSvgColors;
  final bool useFallbackOnly;
  final bool disableSvgFallback;
}
