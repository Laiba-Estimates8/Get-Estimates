import 'package:go_router/go_router.dart';
import 'package:app/core/router/app_router.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/shared/widgets/responsive_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class FabricatorLetsCalculatePage extends StatefulWidget {
  const FabricatorLetsCalculatePage({super.key});

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  @override
  State<FabricatorLetsCalculatePage> createState() =>
      _FabricatorLetsCalculatePageState();
}

class _FabricatorLetsCalculatePageState
    extends State<FabricatorLetsCalculatePage> {
  int _selectedIndex = -1;

  static const _items = [
    _NeedEstimateItem(
      label: 'Doors & Gate',
      svgAsset: 'assets/images/fabricator_main_gate_icon.svg',
      pngAsset: 'assets/images/fabricator_main_gate_icon.png',
    ),
    _NeedEstimateItem(
      label: 'Windows',
      svgAsset: 'assets/images/fabricator_windows_icon.svg',
    ),
    _NeedEstimateItem(
      label: 'Railings & Grills',
      svgAsset: 'assets/images/fabricator_safety_grills_icon.svg',
    ),
    _NeedEstimateItem(
      label: 'Wardrobes & Panels',
      svgAsset: 'assets/images/fabricator_wardrobes_panels_icon.svg',
    ),
    _NeedEstimateItem(
      label: 'Space Designer',
      svgAsset: 'assets/images/fabricator_space_designer_icon.svg',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    return ResponsivePage(
      designWidth: FabricatorLetsCalculatePage._designWidth,
      designHeight: FabricatorLetsCalculatePage._designHeight,
      backgroundColor: AppColors.pageBackground(context),
      statusBarForegroundColor: isDark ? Colors.white : Colors.black,
      builder: (context, data) {
        return Stack(
          children: [
            SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(0, 0, 0, data.sy(24)),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: data.sx(24)),
                child: Column(
                  children: [
                    SizedBox(height: data.sy(59)),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: InkWell(
                        onTap: () => context.canPop() ? context.pop() : null,
                        borderRadius: BorderRadius.circular(data.sr(10)),
                        child: Container(
                          width: data.sr(27).clamp(24.0, 27.0),
                          height: data.sr(27).clamp(24.0, 27.0),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceFor(context),
                            border: Border.all(
                              color: AppColors.borderFor(context),
                            ),
                            borderRadius: BorderRadius.circular(data.sr(10)),
                          ),
                          child: Icon(
                            Icons.arrow_back_ios_new_rounded,
                            size: data.sr(13).clamp(11.0, 13.0),
                            color: AppColors.textFor(context),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(height: data.sy(22)),
                    Text(
                      "Let's Calculate",
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: data.sp(40).clamp(26.0, 40.0),
                        color: AppColors.textFor(context),
                      ),
                    ),
                    SizedBox(height: data.sy(8)),
                    Text(
                      'What You Need To Estimate',
                      style: TextStyle(
                        fontWeight: FontWeight.w500,
                        fontSize: data.sp(16).clamp(13.0, 16.0),
                        color: AppColors.mutedFor(context),
                      ),
                    ),
                    SizedBox(height: data.sy(24)),
                    for (int i = 0; i < _items.length; i++) ...[
                      _NeedEstimateCard(
                        data: data,
                        item: _items[i],
                        selected: i == _selectedIndex,
                        onTap: () {
                          setState(() => _selectedIndex = i);
                          if (i == 0) {
                            context.pushNamed(
                              AppRouter.fabricatorLetsCalculateDoorsGate,
                            );
                          } else if (i == 1) {
                            context.pushNamed(
                              AppRouter.fabricatorWindowEstimate,
                            );
                          } else if (i == 2) {
                            context.pushNamed(AppRouter.fabricatorSafetyGrills);
                          } else if (i == 3) {
                            context.pushNamed(
                              AppRouter.fabricatorWardrobePanels,
                            );
                          } else if (i == 4) {
                            context.pushNamed(
                              AppRouter.fabricatorSpaceDesigner,
                            );
                          }
                        },
                      ),
                      if (i != _items.length - 1) SizedBox(height: data.sy(16)),
                    ],
                  ],
                ),
              ),
            ),
          ],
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
    final isDark = AppColors.isDark(context);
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
              color: selected ? null : AppColors.surfaceFor(context),
              gradient: selected ? AppColors.primaryGrGradient : null,
              borderRadius: BorderRadius.circular(data.sr(14)),
              border: Border.all(
                color: selected
                    ? (isDark ? AppColors.darkText : Colors.white)
                    : AppColors.borderFor(context),
                width: selected ? 1.4 : 0.9,
              ),
              boxShadow: [
                BoxShadow(
                  color: isDark
                      ? const Color(0x14000000)
                      : const Color(0x12000000),
                  blurRadius: 12,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              children: [
                SizedBox(
                  height: data.sy(56).clamp(52.0, 56.0),
                  child: Center(
                    child: SizedBox(
                      width: data.sr(48).clamp(42.0, 48.0),
                      height: data.sr(48).clamp(42.0, 48.0),
                      child: item.pngAsset != null
                          ? Image.asset(
                              item.pngAsset!,
                              fit: BoxFit.contain,
                              color: selected ? Colors.white : Colors.black,
                              colorBlendMode: BlendMode.srcIn,
                              errorBuilder: (context, error, stackTrace) {
                                return SvgPicture.asset(
                                  item.svgAsset,
                                  fit: BoxFit.contain,
                                  colorFilter: ColorFilter.mode(
                                    selected
                                        ? Colors.white
                                        : AppColors.textFor(context),
                                    BlendMode.srcIn,
                                  ),
                                );
                              },
                            )
                          : SvgPicture.asset(
                              item.svgAsset,
                              fit: BoxFit.contain,
                              colorFilter: ColorFilter.mode(
                                selected
                                    ? Colors.white
                                    : AppColors.textFor(context),
                                BlendMode.srcIn,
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
                        : AppColors.textFor(context),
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
  });

  final String label;
  final String svgAsset;
  final String? pngAsset;
}
