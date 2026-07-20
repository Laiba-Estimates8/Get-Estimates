import 'package:app/app/router/app_router.dart';
import 'package:app/shared/widgets/embedded_svg_picture.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/shared/widgets/home_owner_mint_sheet_layout.dart';
import 'package:app/shared/presentation/responsive_page.dart';
import 'package:flutter/material.dart';

class HomeOwnerLetsCalculatePage extends StatefulWidget {
  const HomeOwnerLetsCalculatePage({super.key});

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  @override
  State<HomeOwnerLetsCalculatePage> createState() =>
      _HomeOwnerLetsCalculatePageState();
}

class _HomeOwnerLetsCalculatePageState
    extends State<HomeOwnerLetsCalculatePage> {
  int _selectedIndex = -1;

  static const _items = [
    _NeedEstimateItem(
      label: 'Doors & Gate',
      svgAsset: 'assets/images/home_owner_doors_gate_category_icon.svg',
      pngAsset: 'assets/images/home_owner_doors_gate_category_icon@3x.png',
      pngAssetTintedWhite:
          'assets/images/home_owner_doors_gate_category_icon_tinted_white@3x.png',
      pngAssetTintedBlack:
          'assets/images/home_owner_doors_gate_category_icon_tinted_black@3x.png',
      preserveSvgColors: true,
    ),
    _NeedEstimateItem(
      label: 'Windows',
      svgAsset: 'assets/images/home_owner_windows_icon.svg',
      pngAsset: 'assets/images/home_owner_windows_icon@3x.png',
      pngAssetTintedWhite:
          'assets/images/home_owner_windows_icon_tinted_white@3x.png',
      pngAssetTintedBlack:
          'assets/images/home_owner_windows_icon_tinted_black@3x.png',
      preserveSvgColors: true,
    ),
    _NeedEstimateItem(
      label: 'Railings & Grills',
      svgAsset: 'assets/images/home_owner_safety_grills_icon.svg',
      pngAsset: 'assets/images/home_owner_safety_grills_icon@3x.png',
      pngAssetTintedWhite:
          'assets/images/home_owner_safety_grills_icon_tinted_white@3x.png',
      pngAssetTintedBlack:
          'assets/images/home_owner_safety_grills_icon_tinted_black@3x.png',
      preserveSvgColors: true,
    ),
    _NeedEstimateItem(
      label: 'Wardrobes & Panels',
      svgAsset: 'assets/images/home_owner_wardrobes_panels_icon.svg',
      pngAsset: 'assets/images/home_owner_wardrobes_panels_icon@3x.png',
      pngAssetTintedWhite:
          'assets/images/home_owner_wardrobes_panels_icon_tinted_white@3x.png',
      pngAssetTintedBlack:
          'assets/images/home_owner_wardrobes_panels_icon_tinted_black@3x.png',
      preserveSvgColors: true,
    ),
    _NeedEstimateItem(
      label: 'Space Designer',
      svgAsset: 'assets/images/home_owner_space_designer_icon.svg',
      pngAsset: 'assets/images/home_owner_space_designer_icon@3x.png',
      pngAssetTintedWhite:
          'assets/images/home_owner_space_designer_icon_tinted_white@3x.png',
      pngAssetTintedBlack:
          'assets/images/home_owner_space_designer_icon_tinted_black@3x.png',
      preserveSvgColors: true,
    ),
    _NeedEstimateItem(
      label: 'Ceilings',
      svgAsset: 'assets/images/home_owner_ceilings_icon.svg',
      pngAsset: 'assets/images/home_owner_ceilings_icon@3x.png',
      pngAssetTintedWhite:
          'assets/images/home_owner_ceilings_icon_tinted_white@3x.png',
      pngAssetTintedBlack:
          'assets/images/home_owner_ceilings_icon_tinted_black@3x.png',
      preserveSvgColors: true,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return ResponsivePage(
      designWidth: HomeOwnerLetsCalculatePage._designWidth,
      designHeight: HomeOwnerLetsCalculatePage._designHeight,
      backgroundColor: HomeOwnerMintSheetColors.mintBackground,
      statusBarForegroundColor: Colors.black,
      builder: (context, data) {
        return HomeOwnerFullBleedRouteBody(
          backdrop: HomeOwnerMintSheetColors.mintBackground,
          child: HomeOwnerMintSheetBody(
            data: data,
            sheetBottomPadding: 24,
            header: HomeOwnerMintMessagesHeaderRow(
              data: data,
              title: "Let's Calculate",
              onBack: () => Navigator.of(context).maybePop(),
            ),
            sheetChild: SingleChildScrollView(
              child: Column(
                children: [
                  for (int i = 0; i < _items.length; i++) ...[
                    _NeedEstimateCard(
                      data: data,
                      item: _items[i],
                      selected: i == _selectedIndex,
                      onTap: () {
                        setState(() => _selectedIndex = i);
                        if (i == 0) {
                          AppRouter.push(
                            context,
                            AppRouter.homeOwnerLetsCalculateDoorsGate,
                          );
                        } else if (i == 1) {
                          AppRouter.push(
                            context,
                            AppRouter.homeOwnerInspirationGallery,
                            arguments: const {
                              'flowKind': 'windowEstimate',
                              'flowLabel': 'Windows',
                              'materialType': 'UPVC',
                              'galleryFirstToMeasurements': true,
                            },
                          );
                        } else if (i == 2) {
                          AppRouter.push(
                            context,
                            AppRouter.homeOwnerSafetyGrills,
                            arguments: const {
                              'flowKind': 'safetyGrills',
                              'flowLabel': 'Railings & Grills',
                              'materialType': 'UPVC',
                            },
                          );
                        } else if (i == 3) {
                          AppRouter.push(
                            context,
                            AppRouter.homeOwnerWardrobePanels,
                          );
                        } else if (i == 4) {
                          AppRouter.push(
                            context,
                            AppRouter.homeOwnerSpaceDesigner,
                          );
                        } else if (i == 5) {
                          AppRouter.push(context, AppRouter.homeOwnerCeilings);
                        }
                      },
                    ),
                    if (i != _items.length - 1) SizedBox(height: data.sy(16)),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _NeedEstimateCard extends StatelessWidget {
  const _NeedEstimateCard({
    required this.data,
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final ResponsivePageData data;
  final _NeedEstimateItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isTablet = data.width >= 700;
    final iconSide = data.sr(48).clamp(42.0, 48.0);
    final iconPx = (iconSide * MediaQuery.devicePixelRatioOf(context))
        .round()
        .clamp(64, 768);
    final pngAsset = item.preserveSvgColors
        ? item.pngAsset
        : (selected ? item.pngAssetTintedWhite : item.pngAssetTintedBlack);
    return Align(
      child: SizedBox(
        width: (isTablet ? data.width * 0.3 : data.sx(269)).clamp(220.0, 300.0),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(data.sr(8)),
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: isTablet
                  ? (data.width * 0.018).clamp(14.0, 20.0)
                  : homeOwnerTabletInset(data),
              vertical: isTablet ? data.sy(12).clamp(10.0, 14.0) : data.sy(16),
            ),
            decoration: BoxDecoration(
              color: selected ? null : Colors.white,
              gradient: selected ? AppColors.primaryGrGradient : null,
              borderRadius: BorderRadius.circular(data.sr(8)),
              border: selected
                  ? Border.all(color: Colors.white, width: 2)
                  : Border.all(
                      color: HomeOwnerMintSheetColors.innerCardBorder,
                      width: 1,
                    ),
            ),
            child: Column(
              children: [
                SizedBox(
                  height: data.sy(56).clamp(52.0, 56.0),
                  child: Center(
                    child: SizedBox.square(
                      dimension: iconSide,
                      child: FittedBox(
                        fit: BoxFit.contain,
                        child: SizedBox.square(
                          dimension: iconSide,
                          child: RepaintBoundary(
                            child: pngAsset != null
                                ? Image.asset(
                                    pngAsset,
                                    fit: BoxFit.contain,
                                    filterQuality: FilterQuality.low,
                                    cacheWidth: iconPx,
                                    cacheHeight: iconPx,
                                    color: null,
                                    colorBlendMode: null,
                                    errorBuilder: (context, error, stackTrace) {
                                      return EmbeddedSvgPicture.asset(
                                        item.svgAsset,
                                        width: iconSide,
                                        height: iconSide,
                                        fit: BoxFit.contain,
                                        colorFilter: item.preserveSvgColors
                                            ? null
                                            : ColorFilter.mode(
                                                selected
                                                    ? Colors.white
                                                    : Colors.black,
                                                BlendMode.srcIn,
                                              ),
                                      );
                                    },
                                  )
                                : EmbeddedSvgPicture.asset(
                                    item.svgAsset,
                                    width: iconSide,
                                    height: iconSide,
                                    fit: BoxFit.contain,
                                    colorFilter: item.preserveSvgColors
                                        ? null
                                        : ColorFilter.mode(
                                            selected
                                                ? Colors.white
                                                : Colors.black,
                                            BlendMode.srcIn,
                                          ),
                                  ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                SizedBox(height: data.sy(4)),
                Text(
                  item.label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontWeight: FontWeight.w500,
                    fontSize: isTablet
                        ? data.sp(13).clamp(12.0, 13.0)
                        : data.sp(14).clamp(12.0, 14.0),
                    color: selected
                        ? const Color(0xFFE6E6E6)
                        : const Color(0xFF161A1D),
                  ),
                ),
              ],
            ),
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
    this.pngAsset,
    this.pngAssetTintedWhite,
    this.pngAssetTintedBlack,
    this.preserveSvgColors = false,
  });

  final String label;
  final String svgAsset;
  final String? pngAsset;
  final String? pngAssetTintedWhite;
  final String? pngAssetTintedBlack;
  final bool preserveSvgColors;
}
