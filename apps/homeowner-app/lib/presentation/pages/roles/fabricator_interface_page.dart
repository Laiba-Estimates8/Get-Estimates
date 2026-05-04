import 'package:app/app/router/app_router.dart';
import 'package:app/core/home_owner/embedded_svg_picture.dart';
import 'package:app/core/home_owner/home_owner_category_map.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:flutter/material.dart';
class FabricatorInterfacePage extends StatefulWidget {
  const FabricatorInterfacePage({super.key});

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  @override
  State<FabricatorInterfacePage> createState() =>
      _FabricatorInterfacePageState();
}

class _FabricatorInterfacePageState extends State<FabricatorInterfacePage> {
  int _selectedIndex = 0;

  static final _items = <_FabricatorCategoryItem>[
    _FabricatorCategoryItem(
      label: HomeOwnerCategoryMap.mainGate.label,
      svgAsset: HomeOwnerCategoryMap.mainGate.svgAsset!,
      pngAsset: HomeOwnerCategoryMap.mainGate.pngAsset,
      routeName: AppRouter.fabricatorMainGate,
    ),
    _FabricatorCategoryItem(
      label: 'Windows Estimate',
      svgAsset: HomeOwnerCategoryMap.windowsMain.svgAsset!,
      routeName: AppRouter.fabricatorWindowsEstimate,
    ),
    _FabricatorCategoryItem(
      label: HomeOwnerCategoryMap.safetyGrillsMain.label,
      svgAsset: HomeOwnerCategoryMap.safetyGrillsMain.svgAsset!,
      routeName: AppRouter.fabricatorSafetyGrills,
    ),
    _FabricatorCategoryItem(
      label: 'Wardrobe Panels',
      svgAsset: HomeOwnerCategoryMap.wardrobePanelsMain.svgAsset!,
      routeName: AppRouter.fabricatorWardrobePanels,
    ),
  ];

  Future<void> _handleCategoryTap(int index) async {
    setState(() => _selectedIndex = index);
    await Future<void>.delayed(const Duration(milliseconds: 100));
    if (!mounted) return;
    await Navigator.of(context).pushNamed(_items[index].routeName);
    if (!mounted) return;
    setState(() => _selectedIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    return ResponsivePage(
      designWidth: FabricatorInterfacePage._designWidth,
      designHeight: FabricatorInterfacePage._designHeight,
      backgroundColor: const Color(0xFFF0F5F3),
      statusBarForegroundColor: Colors.black,
      builder: (context, data) {
        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            data.sx(16),
            data.sy(56),
            data.sx(16),
            data.sy(24),
          ),
          child: Column(
            children: [
              for (int i = 0; i < _items.length; i++) ...[
                _FabricatorCategoryCard(
                  data: data,
                  item: _items[i],
                  selected: i == _selectedIndex,
                  onTap: () => _handleCategoryTap(i),
                ),
                if (i != _items.length - 1) SizedBox(height: data.sy(12)),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _FabricatorCategoryCard extends StatelessWidget {
  const _FabricatorCategoryCard({
    required this.data,
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final ResponsivePageData data;
  final _FabricatorCategoryItem item;
  final bool selected;
  final VoidCallback onTap;

  String? _bucketATintedPngAsset(String svgAsset) {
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
    final suffix = selected ? '_tinted_white@3x.png' : '_tinted_161a1d@3x.png';
    return svgAsset.replaceFirst('.svg', suffix);
  }

  @override
  Widget build(BuildContext context) {
    final iconSide = data.sr(40).clamp(34.0, 42.0);
    final iconPx = (iconSide * MediaQuery.devicePixelRatioOf(context))
        .round()
        .clamp(64, 768);
    final tintedPngAsset = _bucketATintedPngAsset(item.svgAsset);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(data.sr(8)),
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(
          horizontal: data.sx(16),
          vertical: data.sy(18),
        ),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF4C8F70) : const Color(0xFFF7F7F7),
          borderRadius: BorderRadius.circular(data.sr(8)),
        ),
        child: Column(
          children: [
            SizedBox(
              height: data.sy(44).clamp(40.0, 48.0),
              child: Center(
                child: RepaintBoundary(
                  child: SizedBox(
                    width: iconSide,
                    height: iconSide,
                    child: tintedPngAsset != null
                        ? Image.asset(
                            tintedPngAsset,
                            fit: BoxFit.contain,
                            filterQuality: FilterQuality.low,
                            cacheWidth: iconPx,
                            cacheHeight: iconPx,
                            color: null,
                            colorBlendMode: null,
                            errorBuilder: (context, error, stackTrace) {
                              return EmbeddedSvgPicture.asset(
                                item.svgAsset,
                                fit: BoxFit.contain,
                                colorFilter: ColorFilter.mode(
                                  selected
                                      ? Colors.white
                                      : const Color(0xFF161A1D),
                                  BlendMode.srcIn,
                                ),
                              );
                            },
                          )
                        : EmbeddedSvgPicture.asset(
                            item.svgAsset,
                            fit: BoxFit.contain,
                            colorFilter: ColorFilter.mode(
                              selected ? Colors.white : const Color(0xFF161A1D),
                              BlendMode.srcIn,
                            ),
                          ),
                  ),
                ),
              ),
            ),
            SizedBox(height: data.sy(6)),
            Text(
              item.label,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: selected ? Colors.white : const Color(0xFF161A1D),
                fontWeight: FontWeight.w500,
                fontSize: data.sp(14).clamp(12.0, 14.0),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FabricatorCategoryItem {
  const _FabricatorCategoryItem({
    required this.label,
    required this.svgAsset,
    required this.routeName,
    this.pngAsset,
  });

  final String label;
  final String svgAsset;
  final String routeName;
  final String? pngAsset;
}
