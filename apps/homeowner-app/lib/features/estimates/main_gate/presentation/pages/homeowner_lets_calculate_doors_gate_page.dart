import 'package:app/app/router/app_router.dart';
import 'package:app/shared/models/home_owner_category_map.dart';
import 'package:app/shared/widgets/home_owner_abstract_mint_option_card.dart';
import 'package:app/shared/widgets/home_owner_mint_sheet_layout.dart';
import 'package:app/shared/presentation/responsive_page.dart';
import 'package:flutter/material.dart';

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

  /// Main Gate / Room Door artwork sits in a smaller region of the 1080×1080 viewBox than Entrance Door; scale up for visual balance.
  static const double _mainGateIconScale = 1.3;
  static const double _roomDoorIconScale = 0.92;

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
      svgAsset: HomeOwnerCategoryMap.mainGate.svgAsset,
      pngAsset: HomeOwnerCategoryMap.mainGate.pngAsset,
      preserveSvgColors: HomeOwnerCategoryMap.mainGate.preserveSvgColors,
      fallbackIcon: Icons.garage_outlined,
      useFallbackOnly: false,
      disableSvgFallback: false,
    ),
    _NeedEstimateItem(
      label: HomeOwnerCategoryMap.entranceDoor.label,
      svgAsset: HomeOwnerCategoryMap.entranceDoor.svgAsset,
      pngAsset: HomeOwnerCategoryMap.entranceDoor.pngAsset,
      preserveSvgColors: HomeOwnerCategoryMap.entranceDoor.preserveSvgColors,
      fallbackIcon: Icons.door_front_door_outlined,
    ),
    _NeedEstimateItem(
      label: HomeOwnerCategoryMap.roomDoor.label,
      svgAsset: HomeOwnerCategoryMap.roomDoor.svgAsset,
      pngAsset: HomeOwnerCategoryMap.roomDoor.pngAsset,
      preserveSvgColors: HomeOwnerCategoryMap.roomDoor.preserveSvgColors,
      fallbackIcon: Icons.meeting_room_outlined,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final dark = HomeOwnerMintSheetColors.isDark(context);
    final pageBackground = HomeOwnerMintSheetColors.mintBackgroundOf(context);
    final iconTint = dark ? Colors.white : Colors.black;
    return ResponsivePage(
      designWidth: HomeOwnerLetsCalculateDoorsGatePage._designWidth,
      designHeight: HomeOwnerLetsCalculateDoorsGatePage._designHeight,
      backgroundColor: pageBackground,
      builder: (context, data) {
        return HomeOwnerFullBleedRouteBody(
          backdrop: pageBackground,
          child: HomeOwnerMintSheetBody(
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
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: Builder(
                      builder: (context) {
                        final isTablet = data.width >= 700;
                        final useHorizontalTabletLayout =
                            isTablet && data.width > data.height;
                        final cards = <Widget>[
                          for (int i = 0; i < _items.length; i++)
                            HomeOwnerAbstractMintOptionCard(
                              data: data,
                              designWidth: _buttonDesignWidth,
                              designHeight: _buttonDesignHeight,
                              backgroundAnimation: _bgMotion,
                              tileIndex: i,
                              selected: i == _selectedIndex,
                              inRow: isTablet,
                              iconOffset: Offset.zero,
                              iconScale: i == 0
                                  ? _mainGateIconScale
                                  : (i == 2 ? _roomDoorIconScale : 1.0),
                              onTap: () {
                                if (i == 0) {
                                  AppRouter.push(
                                    context,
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
                                  AppRouter.push(
                                    context,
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
                                  AppRouter.push(
                                    context,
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
                              label: _items[i].label,
                              iconBuilder:
                                  (
                                    context, {
                                    required side,
                                    required selected,
                                    required maxSide,
                                  }) {
                                    final item = _items[i];
                                    final currentIconTint = selected
                                        ? Colors.white
                                        : iconTint;
                                    if (item.useFallbackOnly) {
                                      return Icon(
                                        item.fallbackIcon,
                                        color: currentIconTint,
                                        size: side * 0.72,
                                      );
                                    }
                                    if (item.pngAsset != null) {
                                      return Image.asset(
                                        item.pngAsset!,
                                        fit: BoxFit.contain,
                                        color: item.preserveSvgColors
                                            ? null
                                            : currentIconTint,
                                        colorBlendMode: item.preserveSvgColors
                                            ? null
                                            : BlendMode.srcIn,
                                        errorBuilder:
                                            (context, error, stackTrace) {
                                              final svgAsset =
                                                  item.svgAsset?.trim() ?? '';
                                              if (item.disableSvgFallback ||
                                                  svgAsset.isEmpty) {
                                                return Icon(
                                                  item.fallbackIcon,
                                                  color: currentIconTint,
                                                  size: side * 0.72,
                                                );
                                              }
                                              return homeOwnerMintTileEmbeddedSvg(
                                                asset: svgAsset,
                                                side: side,
                                                selected: selected,
                                                preserveSvgColors:
                                                    item.preserveSvgColors,
                                                fallbackIcon: item.fallbackIcon,
                                              );
                                            },
                                      );
                                    }
                                    final svgAsset = item.svgAsset?.trim() ?? '';
                                    if (svgAsset.isEmpty) {
                                      return Icon(
                                        item.fallbackIcon,
                                        color: currentIconTint,
                                        size: side * 0.72,
                                      );
                                    }
                                    return homeOwnerMintTileEmbeddedSvg(
                                      asset: svgAsset,
                                      side: side,
                                      selected: selected,
                                      preserveSvgColors: item.preserveSvgColors,
                                      fallbackIcon: item.fallbackIcon,
                                    );
                                  },
                            ),
                        ];
                        if (useHorizontalTabletLayout) {
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              for (int i = 0; i < cards.length; i++) ...[
                                Expanded(child: cards[i]),
                                if (i != cards.length - 1)
                                  SizedBox(width: data.sx(12)),
                              ],
                            ],
                          );
                        }
                        return Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (int i = 0; i < cards.length; i++) ...[
                              cards[i],
                              if (i != cards.length - 1)
                                SizedBox(height: data.sy(14)),
                            ],
                          ],
                        );
                      },
                    ),
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }
}

class _NeedEstimateItem {
  const _NeedEstimateItem({
    required this.label,
    this.svgAsset,
    required this.fallbackIcon,
    this.pngAsset,
    this.preserveSvgColors = false,
    this.useFallbackOnly = false,
    this.disableSvgFallback = false,
  });

  final String label;
  final String? svgAsset;
  final IconData fallbackIcon;
  final String? pngAsset;
  final bool preserveSvgColors;
  final bool useFallbackOnly;
  final bool disableSvgFallback;
}
