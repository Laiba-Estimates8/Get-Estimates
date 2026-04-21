import 'package:app/app/router/app_router.dart';
import 'package:app/core/home_owner/embedded_svg_picture.dart';
import 'package:app/core/home_owner/home_owner_category_map.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/presentation/widgets/home_owner_mint_sheet_layout.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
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
    extends State<HomeOwnerWardrobePanelsPage> {
  int _selectedIndex = -1;

  /// Same tile proportions as [HomeOwnerLetsCalculateDoorsGatePage].
  static const double _buttonDesignWidth = 1200;
  static const double _buttonDesignHeight = 665;

  static final _items = [
    _WardrobeOptionItem(
      label: HomeOwnerCategoryMap.kitchenWardrobe.label,
      svgAsset: HomeOwnerCategoryMap.kitchenWardrobe.svgAsset!,
      fallbackIcon: Icons.kitchen_outlined,
    ),
    _WardrobeOptionItem(
      label: HomeOwnerCategoryMap.clothingWardrobe.label,
      svgAsset: HomeOwnerCategoryMap.clothingWardrobe.svgAsset!,
      fallbackIcon: Icons.checkroom_outlined,
    ),
    _WardrobeOptionItem(
      label: HomeOwnerCategoryMap.aluminumPanel.label,
      svgAsset: HomeOwnerCategoryMap.aluminumPanel.svgAsset!,
      fallbackIcon: Icons.meeting_room_outlined,
    ),
  ];

  Future<void> _handleItemTap(int i) async {
    setState(() => _selectedIndex = i);
    await Future<void>.delayed(const Duration(milliseconds: 120));
    if (!mounted) return;

    if (i == 0) {
      await Navigator.of(context).pushNamed(
        AppRouter.homeOwnerInspirationGallery,
        arguments: const {
          'flowKind': 'kitchenWardrobe',
          'flowLabel': 'Kitchen Wardrobe',
          'wardrobeSubCategoryId': 'kitchen_wardrobe',
          'materialType': 'UPVC',
        },
      );
    } else if (i == 1) {
      await Navigator.of(context).pushNamed(
        AppRouter.homeOwnerInspirationGallery,
        arguments: const {
          'flowKind': 'clothingWardrobe',
          'flowLabel': 'Clothing Wardrobe',
          'wardrobeSubCategoryId': 'clothing_wardrobe',
          'materialType': 'UPVC',
        },
      );
    } else if (i == 2) {
      await Navigator.of(context).pushNamed(
        AppRouter.homeOwnerAluminumPanels,
        arguments: const {
          'flowKind': 'aluminumPanel',
          'flowLabel': 'Aluminum Panel',
          'wardrobeSubCategoryId': 'aluminum_panel',
          'materialType': 'Aluminum',
        },
      );
    }

    if (!mounted) return;
    setState(() => _selectedIndex = -1);
  }

  @override
  Widget build(BuildContext context) {
    return ResponsivePage(
      designWidth: HomeOwnerWardrobePanelsPage._designWidth,
      designHeight: HomeOwnerWardrobePanelsPage._designHeight,
      backgroundColor: HomeOwnerMintSheetColors.mintBackground,
      statusBarForegroundColor: Colors.black,
      builder: (context, data) {
        return HomeOwnerMintSheetBody(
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
                child: ConstrainedBox(
                  constraints:
                      BoxConstraints(minHeight: constraints.maxHeight),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (int i = 0; i < _items.length; i++) ...[
                        _WardrobeDoorsStyleCard(
                          data: data,
                          designWidth: _buttonDesignWidth,
                          designHeight: _buttonDesignHeight,
                          item: _items[i],
                          selected: i == _selectedIndex,
                          onTap: () => _handleItemTap(i),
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

class _WardrobeOptionItem {
  const _WardrobeOptionItem({
    required this.label,
    required this.svgAsset,
    required this.fallbackIcon,
  });

  final String label;
  final String svgAsset;
  final IconData fallbackIcon;
}

/// Same structure as [HomeOwnerLetsCalculateDoorsGatePage] / [_NeedEstimateCard] (SVG path).
class _WardrobeDoorsStyleCard extends StatelessWidget {
  const _WardrobeDoorsStyleCard({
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
  final _WardrobeOptionItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = data.sr(8);
    return AspectRatio(
      aspectRatio: designWidth / designHeight,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(radius),
          child: Ink(
            decoration: BoxDecoration(
              color: selected ? null : Colors.white,
              gradient: selected ? AppColors.primaryGrGradient : null,
              borderRadius: BorderRadius.circular(radius),
              border: selected
                  ? Border.all(color: Colors.white, width: 2)
                  : Border.all(
                      color: HomeOwnerMintSheetColors.innerCardBorder,
                      width: 1,
                    ),
            ),
            child: Padding(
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
                          final side = (c.maxHeight * 0.42)
                              .clamp(40.0, data.sr(88).clamp(72.0, 96.0));
                          return SizedBox(
                            width: side,
                            height: side,
                            child: EmbeddedSvgPicture.asset(
                              item.svgAsset,
                              fit: BoxFit.contain,
                              colorFilter: ColorFilter.mode(
                                selected ? Colors.white : Colors.black,
                                BlendMode.srcIn,
                              ),
                              placeholderBuilder: (context) => Center(
                                child: Icon(
                                  item.fallbackIcon,
                                  color:
                                      selected ? Colors.white : Colors.black,
                                  size: side * 0.72,
                                ),
                              ),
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
                          : const Color(0xFF161A1D),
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
