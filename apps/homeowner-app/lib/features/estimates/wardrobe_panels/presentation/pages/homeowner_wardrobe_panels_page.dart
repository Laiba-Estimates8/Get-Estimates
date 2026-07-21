import 'package:app/app/router/app_router.dart';
import 'package:app/shared/models/home_owner_category_map.dart';
import 'package:app/shared/widgets/home_owner_abstract_mint_option_card.dart';
import 'package:app/features/shell/presentation/widgets/home_owner_bottom_nav.dart';
import 'package:app/shared/widgets/home_owner_mint_sheet_layout.dart';
import 'package:app/shared/presentation/responsive_page.dart';
import 'package:flutter/material.dart';

/// Wardrobe & Panels. Tiles match [HomeOwnerLetsCalculateDoorsGatePage].
class HomeOwnerWardrobePanelsPage extends StatefulWidget {
  const HomeOwnerWardrobePanelsPage({super.key});

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  @override
  State<HomeOwnerWardrobePanelsPage> createState() =>
      _HomeOwnerWardrobePanelsPageState();
}

class _HomeOwnerWardrobePanelsPageState
    extends State<HomeOwnerWardrobePanelsPage>
    with SingleTickerProviderStateMixin {
  int _selectedIndex = -1;

  late final AnimationController _bgMotion;

  /// Same tile proportions as [HomeOwnerLetsCalculateDoorsGatePage].
  static const double _buttonDesignWidth = 1200;
  static const double _buttonDesignHeight = 665;

  static final _items = [
    _WardrobeOptionItem(
      label: HomeOwnerCategoryMap.kitchenWardrobe.label,
      svgAsset: HomeOwnerCategoryMap.kitchenWardrobe.svgAsset,
      pngAsset: HomeOwnerCategoryMap.kitchenWardrobe.pngAsset,
      fallbackIcon: Icons.kitchen_outlined,
      preserveSvgColors: HomeOwnerCategoryMap.kitchenWardrobe.preserveSvgColors,
    ),
    _WardrobeOptionItem(
      label: HomeOwnerCategoryMap.clothingWardrobe.label,
      svgAsset: HomeOwnerCategoryMap.clothingWardrobe.svgAsset,
      pngAsset: HomeOwnerCategoryMap.clothingWardrobe.pngAsset,
      fallbackIcon: Icons.checkroom_outlined,
      preserveSvgColors:
          HomeOwnerCategoryMap.clothingWardrobe.preserveSvgColors,
    ),
    _WardrobeOptionItem(
      label: HomeOwnerCategoryMap.aluminumPanel.label,
      svgAsset: HomeOwnerCategoryMap.aluminumPanel.svgAsset,
      pngAsset: HomeOwnerCategoryMap.aluminumPanel.pngAsset,
      fallbackIcon: Icons.meeting_room_outlined,
      preserveSvgColors: HomeOwnerCategoryMap.aluminumPanel.preserveSvgColors,
    ),
  ];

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

  Future<void> _handleItemTap(int i) async {
    setState(() => _selectedIndex = i);
    await Future<void>.delayed(const Duration(milliseconds: 120));
    if (!mounted) return;

    if (i == 0) {
      await AppRouter.push(
        context,
        AppRouter.homeOwnerInspirationGallery,
        arguments: const {
          'flowKind': 'kitchenWardrobe',
          'flowLabel': 'Kitchen Cabinets',
          'wardrobeSubCategoryId': 'kitchen_wardrobe',
          'materialType': 'UPVC',
        },
      );
    } else if (i == 1) {
      await AppRouter.push(
        context,
        AppRouter.homeOwnerInspirationGallery,
        arguments: const {
          'flowKind': 'clothingWardrobe',
          'flowLabel': 'Clothing Wardrobe',
          'wardrobeSubCategoryId': 'clothing_wardrobe',
          'materialType': 'UPVC',
        },
      );
    } else if (i == 2) {
      await AppRouter.push(
        context,
        AppRouter.homeOwnerInspirationGallery,
        arguments: const {
          'flowKind': 'aluminumPanel',
          'flowLabel': 'Wardrobe Panels',
          'wardrobeSubCategoryId': 'aluminum_panel',
          'materialType': 'Aluminum',
          'galleryFirstToMeasurements': true,
        },
      );
    }

    if (!mounted) return;
    setState(() => _selectedIndex = -1);
  }

  @override
  Widget build(BuildContext context) {
    final routeBackdrop = HomeOwnerMintSheetColors.mintBackgroundOf(context);
    return ResponsivePage(
      designWidth: HomeOwnerWardrobePanelsPage._designWidth,
      designHeight: HomeOwnerWardrobePanelsPage._designHeight,
      backgroundColor: routeBackdrop,
      builder: (context, data) {
        return HomeOwnerStackedRouteWithBottomChrome(
          data: data,
          backdrop: routeBackdrop,
          main: HomeOwnerMintSheetBody(
            data: data,
            sheetHorizontalPadding: 16,
            sheetTopPadding: 16,
            sheetBottomPadding: 20,
            header: HomeOwnerMintMessagesHeaderRow(
              data: data,
              title: 'Wardrobe & Panels',
              onBack: () => Navigator.of(context).maybePop(),
            ),
            sheetChild: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  padding: HomeOwnerStackedNavLayout.scrollBottomOnly(
                    context,
                    data,
                  ),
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
                              inRow: useHorizontalTabletLayout,
                              onTap: () => _handleItemTap(i),
                              label: _items[i].label,
                              iconBuilder:
                                  (
                                    context, {
                                    required side,
                                    required selected,
                                    required maxSide,
                                  }) {
                                    final item = _items[i];
                                    final pngAsset =
                                        item.pngAsset?.trim() ?? '';
                                    if (pngAsset.isNotEmpty) {
                                      final iconPx =
                                          (side *
                                                  MediaQuery.devicePixelRatioOf(
                                                    context,
                                                  ))
                                              .round()
                                              .clamp(64, 768);
                                      return RepaintBoundary(
                                        child: Image.asset(
                                          pngAsset,
                                          width: side,
                                          height: side,
                                          fit: BoxFit.contain,
                                          filterQuality: FilterQuality.low,
                                          cacheWidth: iconPx,
                                          cacheHeight: iconPx,
                                          errorBuilder:
                                              (context, error, stackTrace) {
                                                final svgAsset =
                                                    item.svgAsset?.trim() ?? '';
                                                if (svgAsset.isEmpty) {
                                                  return Icon(
                                                    item.fallbackIcon,
                                                    color: selected
                                                        ? Colors.white
                                                        : null,
                                                    size: side * 0.45,
                                                  );
                                                }
                                                return homeOwnerMintTileEmbeddedSvg(
                                                  asset: svgAsset,
                                                  side: side,
                                                  selected: selected,
                                                  preserveSvgColors:
                                                      item.preserveSvgColors,
                                                  fallbackIcon:
                                                      item.fallbackIcon,
                                                );
                                              },
                                        ),
                                      );
                                    }
                                    final svgAsset =
                                        item.svgAsset?.trim() ?? '';
                                    if (svgAsset.isEmpty) {
                                      return Icon(
                                        item.fallbackIcon,
                                        color: selected ? Colors.white : null,
                                        size: side * 0.45,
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
          bottom: HomeOwnerBottomNav(
            data: data,
            activeTab: HomeOwnerNavTab.home,
            disableActiveState: true,
            useViewPaddingBottomInset: true,
            onTabSelected: (i) =>
                HomeOwnerBottomNav.navigateToDashboardTab(context, i),
          ),
        );
      },
    );
  }
}

class _WardrobeOptionItem {
  const _WardrobeOptionItem({
    required this.label,
    this.svgAsset,
    this.pngAsset,
    required this.fallbackIcon,
    required this.preserveSvgColors,
  });

  final String label;
  final String? svgAsset;
  final String? pngAsset;
  final IconData fallbackIcon;
  final bool preserveSvgColors;
}
