import 'package:app/app/router/app_router.dart';
import 'package:app/core/home_owner/home_owner_category_map.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/presentation/widgets/home_owner_mint_sheet_layout.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Illustrator background for Main Gate / Entrance Door / Room Door tiles (inlined fills).
const String _kDoorsGateOptionTileBackgroundSvg =
    'assets/images/home_owner_doors_gate_option_tile_background.svg';

Widget _doorsGateTileSvg({
  required String asset,
  required double side,
  required bool selected,
  required bool preserveSvgColors,
  required IconData fallbackIcon,
}) {
  if (preserveSvgColors) {
    return SvgPicture.asset(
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
  return SvgPicture.asset(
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
    extends State<HomeOwnerLetsCalculateDoorsGatePage> {
  int _selectedIndex = -1;

  /// Design reference size for each option tile (width × height).
  static const double _buttonDesignWidth = 1200;
  static const double _buttonDesignHeight = 665;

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
    required this.onTap,
  });

  final ResponsivePageData data;
  final double designWidth;
  final double designHeight;
  final _NeedEstimateItem item;
  final bool selected;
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
                child: SvgPicture.asset(
                  _kDoorsGateOptionTileBackgroundSvg,
                  fit: BoxFit.cover,
                  alignment: Alignment.center,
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
                                data.sr(152).clamp(120.0, 168.0);
                            final side = (c.maxHeight * 0.74)
                                .clamp(64.0, maxSide);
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
                            return Container(
                              decoration: const BoxDecoration(
                                boxShadow: [
                                  BoxShadow(
                                    color: Color(0x40000000),
                                    blurRadius: 10,
                                    offset: Offset(0, 4),
                                    spreadRadius: 0,
                                  ),
                                ],
                              ),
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
                            : Colors.white,
                        shadows: selected
                            ? null
                            : const [
                                Shadow(
                                  color: Color(0x66000000),
                                  blurRadius: 6,
                                  offset: Offset(0, 1),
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
