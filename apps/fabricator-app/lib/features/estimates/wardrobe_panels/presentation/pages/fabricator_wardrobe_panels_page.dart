import 'package:go_router/go_router.dart';
import 'package:app/app/router/app_router.dart';
import 'package:app/core/fabricator/fabricator_category_map.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/core/shared/presentation/widgets/responsive_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class FabricatorWardrobePanelsPage extends StatefulWidget {
  const FabricatorWardrobePanelsPage({super.key});

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  @override
  State<FabricatorWardrobePanelsPage> createState() =>
      _FabricatorWardrobePanelsPageState();
}

class _FabricatorWardrobePanelsPageState
    extends State<FabricatorWardrobePanelsPage> {
  int _selectedIndex = -1;

  Future<void> _handleItemTap(int i) async {
    setState(() => _selectedIndex = i);
    // Show selected (primary gradient) state briefly before navigation.
    await Future<void>.delayed(const Duration(milliseconds: 120));
    if (!mounted) return;

    if (i == 0) {
      await context.pushNamed(
        AppRouter.fabricatorSafetyGrillsStyle,
        extra: const {
          'flowKind': 'kitchenWardrobe',
          'flowLabel': 'Kitchen Wardrobe',
        },
      );
    } else if (i == 1) {
      await context.pushNamed(
        AppRouter.fabricatorSafetyGrillsStyle,
        extra: const {
          'flowKind': 'clothingWardrobe',
          'flowLabel': 'Clothing Wardrobe',
        },
      );
    } else if (i == 2) {
      await context.pushNamed(
        AppRouter.fabricatorAluminumPanels,
        extra: const {
          'flowKind': 'aluminumPanel',
          'flowLabel': 'Aluminum Panel',
        },
      );
    }

    if (!mounted) return;
    setState(() => _selectedIndex = -1);
  }

  static final _items = [
    _PanelTypeItem(
      label: FabricatorCategoryMap.kitchenWardrobe.label,
      svgAsset: FabricatorCategoryMap.kitchenWardrobe.svgAsset!,
      fallbackIcon: Icons.kitchen_outlined,
    ),
    _PanelTypeItem(
      label: FabricatorCategoryMap.clothingWardrobe.label,
      svgAsset: FabricatorCategoryMap.clothingWardrobe.svgAsset!,
      fallbackIcon: Icons.checkroom_outlined,
    ),
    _PanelTypeItem(
      label: FabricatorCategoryMap.aluminumPanel.label,
      svgAsset: FabricatorCategoryMap.aluminumPanel.svgAsset!,
      fallbackIcon: Icons.meeting_room_outlined,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return ResponsivePage(
      designWidth: FabricatorWardrobePanelsPage._designWidth,
      designHeight: FabricatorWardrobePanelsPage._designHeight,
      backgroundColor: const Color(0xFFF0F5F3),
      statusBarForegroundColor: Colors.black,
      builder: (context, data) {
        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(0, 0, 0, data.sy(24)),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: data.sx(24)),
            child: Column(
              children: [
                SizedBox(height: data.sy(59)),
                Align(
                  alignment: Alignment.centerLeft,
                  child: InkWell(
                    onTap: () => Navigator.of(context).maybePop(),
                    borderRadius: BorderRadius.circular(data.sr(10)),
                    child: Container(
                      width: data.sr(27).clamp(24.0, 27.0),
                      height: data.sr(27).clamp(24.0, 27.0),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.black),
                        borderRadius: BorderRadius.circular(data.sr(10)),
                      ),
                      child: Icon(
                        Icons.arrow_back_ios_new_rounded,
                        size: data.sr(13).clamp(11.0, 13.0),
                        color: Colors.black,
                      ),
                    ),
                  ),
                ),
                SizedBox(height: data.sy(24)),
                Text(
                  'Wardrobe & Panels',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: data.sp(40).clamp(26.0, 40.0),
                    color: Colors.black,
                  ),
                ),
                SizedBox(height: data.sy(8)),
                Text(
                  'What You Need To Estimate',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontWeight: FontWeight.w500,
                    fontSize: data.sp(16).clamp(13.0, 16.0),
                    color: const Color(0xFF646464),
                  ),
                ),
                SizedBox(height: data.sy(26)),
                for (int i = 0; i < _items.length; i++) ...[
                  _PanelTypeCard(
                    data: data,
                    item: _items[i],
                    selected: i == _selectedIndex,
                    onTap: () => _handleItemTap(i),
                  ),
                  if (i != _items.length - 1) SizedBox(height: data.sy(16)),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _PanelTypeCard extends StatelessWidget {
  const _PanelTypeCard({
    required this.data,
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final ResponsivePageData data;
  final _PanelTypeItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Align(
      child: SizedBox(
        width: data.sx(269).clamp(240.0, 269.0),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(data.sr(8)),
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: data.sx(16),
              vertical: data.sy(16),
            ),
            decoration: BoxDecoration(
              color: selected ? null : Colors.white,
              gradient: selected ? AppColors.primaryGrGradient : null,
              borderRadius: BorderRadius.circular(data.sr(8)),
              border: selected
                  ? Border.all(color: Colors.white, width: 2)
                  : null,
            ),
            child: Column(
              children: [
                SizedBox(
                  height: data.sy(56).clamp(52.0, 56.0),
                  child: Center(
                    child: SizedBox(
                      width: data.sr(48).clamp(42.0, 48.0),
                      height: data.sr(48).clamp(42.0, 48.0),
                      child: SvgPicture.asset(
                        item.svgAsset,
                        fit: BoxFit.contain,
                        colorFilter: ColorFilter.mode(
                          selected ? Colors.white : Colors.black,
                          BlendMode.srcIn,
                        ),
                        placeholderBuilder: (context) => Center(
                          child: Icon(
                            item.fallbackIcon,
                            color: selected ? Colors.white : Colors.black,
                            size: data.sr(34).clamp(28.0, 34.0),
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
    );
  }
}

class _PanelTypeItem {
  const _PanelTypeItem({
    required this.label,
    required this.svgAsset,
    required this.fallbackIcon,
  });

  final String label;
  final String svgAsset;
  final IconData fallbackIcon;
}


