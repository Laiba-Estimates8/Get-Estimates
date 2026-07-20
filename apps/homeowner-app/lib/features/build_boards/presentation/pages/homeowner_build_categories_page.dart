import 'package:app/app/router/app_router.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/shell/presentation/widgets/home_owner_bottom_nav.dart';
import 'package:app/shared/presentation/responsive_page.dart';
import 'package:app/shared/widgets/home_owner_mint_sheet_layout.dart';
import 'package:flutter/material.dart';

enum HomeownerBuildCategoryMode { build, renovation }

class HomeownerBuildCategorySelection {
  const HomeownerBuildCategorySelection({
    required this.category,
    required this.mode,
  });

  final String category;
  final HomeownerBuildCategoryMode mode;
}

class HomeownerBuildCategoriesPage extends StatefulWidget {
  const HomeownerBuildCategoriesPage({super.key, required this.mode});

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  final HomeownerBuildCategoryMode mode;

  @override
  State<HomeownerBuildCategoriesPage> createState() =>
      _HomeownerBuildCategoriesPageState();
}

class _HomeownerBuildCategoriesPageState
    extends State<HomeownerBuildCategoriesPage> {
  int _selectedIndex = -1;

  static const _allCategories = <_BuildCategoryItem>[
    _BuildCategoryItem(
      label: 'Architecture',
      description: 'Plans, layouts and structural design',
      imageAsset: 'assets/images/build_category_architecture_3d.png',
      icon: Icons.architecture_rounded,
      color: Color(0xFF4F9672),
    ),
    _BuildCategoryItem(
      label: 'Entrance Door',
      description: 'Main entrance doors and finishes',
      imageAsset: 'assets/images/build_category_entrance_door_3d.png',
      icon: Icons.door_front_door_rounded,
      color: Color(0xFF7E57C2),
    ),
    _BuildCategoryItem(
      label: 'Room Door',
      description: 'Interior doors for every room',
      imageAsset: 'assets/images/build_category_room_door_3d.png',
      icon: Icons.meeting_room_rounded,
      color: Color(0xFF3978C5),
    ),
    _BuildCategoryItem(
      label: 'Main Gate',
      description: 'Exterior gates and entry solutions',
      imageAsset: 'assets/images/build_category_main_gate_3d.png',
      icon: Icons.fence_rounded,
      color: Color(0xFFE56A3A),
    ),
    _BuildCategoryItem(
      label: 'Window',
      description: 'Window styles, frames and glazing',
      imageAsset: 'assets/images/build_category_window_3d.png',
      icon: Icons.window_rounded,
      color: Color(0xFF1595A5),
    ),
    _BuildCategoryItem(
      label: 'Safety Grills',
      description: 'Secure and decorative grill work',
      imageAsset: 'assets/images/build_category_safety_grills_3d.png',
      icon: Icons.grid_on_rounded,
      color: Color(0xFFD65353),
    ),
    _BuildCategoryItem(
      label: 'Railing',
      description: 'Balcony, stair and terrace railings',
      imageAsset: 'assets/images/build_category_railing_3d.png',
      icon: Icons.stairs_rounded,
      color: Color(0xFFD99A19),
    ),
    _BuildCategoryItem(
      label: 'Ceilings',
      description: 'Ceiling design and installation',
      imageAsset: 'assets/images/build_category_ceilings_3d.png',
      icon: Icons.roofing_rounded,
      color: Color(0xFF4E9A55),
    ),
    _BuildCategoryItem(
      label: 'Estimation',
      description: 'Plan and organize project estimates',
      imageAsset: 'assets/images/build_category_estimation_3d.png',
      icon: Icons.calculate_rounded,
      color: Color(0xFF9A4EAD),
    ),
  ];

  List<_BuildCategoryItem> get _categories {
    if (widget.mode == HomeownerBuildCategoryMode.renovation) {
      return _allCategories
          .where((category) => category.label != 'Estimation')
          .toList(growable: false);
    }
    return _allCategories;
  }

  String get _title => widget.mode == HomeownerBuildCategoryMode.build
      ? 'Build Categories'
      : 'Renovation Categories';

  String get _intro => widget.mode == HomeownerBuildCategoryMode.build
      ? 'Choose what you want to build from scratch.'
      : 'Choose the part of your existing space you want to improve.';

  void _goBack(BuildContext context) {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
      return;
    }
    AppRouter.go(context, AppRouter.homeOwnerBuildBoards);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final routeBackdrop = HomeOwnerMintSheetColors.mintBackgroundOf(context);
    final categories = _categories;

    return ResponsivePage(
      designWidth: HomeownerBuildCategoriesPage._designWidth,
      designHeight: HomeownerBuildCategoriesPage._designHeight,
      backgroundColor: routeBackdrop,
      statusBarForegroundColor: isDark ? Colors.white : Colors.black,
      builder: (context, data) {
        return HomeOwnerStackedRouteWithBottomChrome(
          data: data,
          backdrop: routeBackdrop,
          main: HomeOwnerMintSheetBody(
            data: data,
            sheetBottomPadding: 20,
            header: HomeOwnerMintMessagesHeaderRow(
              data: data,
              title: _title,
              onBack: () => _goBack(context),
            ),
            sheetChild: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    data.sx(4),
                    data.sy(2),
                    data.sx(4),
                    data.sy(16),
                  ),
                  child: Text(
                    _intro,
                    style: TextStyle(
                      color: isDark
                          ? AppColors.darkMutedText
                          : AppColors.mutedText,
                      fontSize: data.sp(13.5).clamp(12.0, 14.0),
                      height: 1.4,
                    ),
                  ),
                ),
                Expanded(
                  child: ListView.separated(
                    padding: HomeOwnerStackedNavLayout.scrollBottomOnly(
                      context,
                      data,
                    ),
                    itemCount: categories.length,
                    separatorBuilder: (_, _) => SizedBox(height: data.sy(10)),
                    itemBuilder: (context, index) {
                      final category = categories[index];
                      return _BuildCategoryCard(
                        data: data,
                        item: category,
                        selected: index == _selectedIndex,
                        onTap: () {
                          setState(() => _selectedIndex = index);
                          Navigator.of(context).pop(
                            HomeownerBuildCategorySelection(
                              category: category.label,
                              mode: widget.mode,
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          bottom: HomeOwnerBottomNav(
            data: data,
            activeTab: HomeOwnerNavTab.home,
            disableActiveState: true,
            useViewPaddingBottomInset: true,
            onTabSelected: (index) =>
                HomeOwnerBottomNav.navigateToDashboardTab(context, index),
          ),
        );
      },
    );
  }
}

class _BuildCategoryCard extends StatelessWidget {
  const _BuildCategoryCard({
    required this.data,
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final ResponsivePageData data;
  final _BuildCategoryItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(data.sr(8)),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: double.infinity,
        padding: EdgeInsets.symmetric(
          horizontal: data.sx(18),
          vertical: data.sy(16),
        ),
        decoration: BoxDecoration(
          color: selected
              ? null
              : (isDark
                    ? AppColors.darkSurface
                    : HomeOwnerMintSheetColors.sheetCard),
          gradient: selected ? AppColors.primaryGrGradient : null,
          borderRadius: BorderRadius.circular(data.sr(8)),
          border: Border.all(
            color: selected
                ? Colors.transparent
                : HomeOwnerMintSheetColors.innerCardBorderOf(context),
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0D000000),
              blurRadius: 2,
              offset: Offset(0, 1),
            ),
          ],
        ),
        child: Row(
          children: [
            SizedBox(
              width: data.sr(62).clamp(56.0, 64.0),
              height: data.sr(62).clamp(56.0, 64.0),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    width: data.sr(48),
                    height: data.sr(48),
                    decoration: BoxDecoration(
                      color: selected
                          ? Colors.white.withValues(alpha: 0.14)
                          : item.color.withValues(alpha: 0.09),
                      shape: BoxShape.circle,
                    ),
                  ),
                  Image.asset(
                    item.imageAsset,
                    width: data.sr(62).clamp(56.0, 64.0),
                    height: data.sr(62).clamp(56.0, 64.0),
                    fit: BoxFit.contain,
                    filterQuality: FilterQuality.high,
                    errorBuilder: (_, _, _) => Icon(
                      item.icon,
                      color: selected ? Colors.white : item.color,
                      size: data.sr(25),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: data.sx(16)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.label,
                    style: TextStyle(
                      color: selected
                          ? Colors.white
                          : (isDark ? AppColors.darkText : AppColors.text),
                      fontSize: data.sp(16).clamp(14.0, 16.0),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: data.sy(3)),
                  Text(
                    item.description,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: selected
                          ? Colors.white.withValues(alpha: 0.8)
                          : (isDark
                                ? AppColors.darkMutedText
                                : AppColors.mutedText),
                      fontSize: data.sp(11.5).clamp(10.5, 12.0),
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: selected
                  ? Colors.white
                  : (isDark ? AppColors.darkMutedText : AppColors.mutedText),
            ),
          ],
        ),
      ),
    );
  }
}

class _BuildCategoryItem {
  const _BuildCategoryItem({
    required this.label,
    required this.description,
    required this.imageAsset,
    required this.icon,
    required this.color,
  });

  final String label;
  final String description;
  final String imageAsset;
  final IconData icon;
  final Color color;
}
