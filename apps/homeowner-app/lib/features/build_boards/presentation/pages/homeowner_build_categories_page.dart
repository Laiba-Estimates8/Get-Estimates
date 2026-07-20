import 'dart:ui';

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
  const HomeownerBuildCategoriesPage({
    super.key,
    required this.mode,
    this.initialCategory,
  });

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  final HomeownerBuildCategoryMode mode;
  final String? initialCategory;

  @override
  State<HomeownerBuildCategoriesPage> createState() =>
      _HomeownerBuildCategoriesPageState();
}

class _HomeownerBuildCategoriesPageState
    extends State<HomeownerBuildCategoriesPage> {
  int _selectedIndex = -1;
  late List<_BuildCategoryItem> _categories;
  String? _draggedCategoryId;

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

  @override
  void initState() {
    super.initState();
    _categories = _allCategories
        .where(
          (category) =>
              widget.mode == HomeownerBuildCategoryMode.build ||
              category.label != 'Estimation',
        )
        .map(
          (category) => category.copyWith(
            id: 'build-category-${category.label.toLowerCase().replaceAll(' ', '-')}',
          ),
        )
        .toList();
    _selectedIndex = _categories.indexWhere(
      (category) => category.label == widget.initialCategory,
    );
  }

  Future<void> _renameCategory(int index) async {
    if (_categories[index].label == 'Estimation') return;
    var draftName = _categories[index].label;
    final renamed = await showGeneralDialog<String>(
      context: context,
      barrierDismissible: true,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      barrierColor: Colors.black.withValues(alpha: 0.28),
      transitionDuration: const Duration(milliseconds: 320),
      pageBuilder: (dialogContext, _, _) => _GlassRenameDialog(
        initialName: draftName,
        imageAsset: _categories[index].imageAsset,
        accentColor: _categories[index].color,
        onChanged: (value) => draftName = value,
        onCancel: () => Navigator.of(dialogContext).pop(),
        onSave: () => Navigator.of(dialogContext).pop(draftName),
      ),
      transitionBuilder: (_, animation, _, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutBack,
          reverseCurve: Curves.easeInCubic,
        );
        return FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.86, end: 1).animate(curved),
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.08),
                end: Offset.zero,
              ).animate(curved),
              child: child,
            ),
          ),
        );
      },
    );
    if (!mounted || renamed == null || renamed.trim().isEmpty) return;
    setState(() {
      _categories[index] = _categories[index].copyWith(label: renamed.trim());
    });
  }

  void _duplicateCategory(int index) {
    final source = _categories[index];
    setState(() {
      _categories.insert(
        index + 1,
        source.copyWith(
          id: '${source.id}-${DateTime.now().microsecondsSinceEpoch}',
          label: 'Copy of ${source.label}',
        ),
      );
      if (_selectedIndex > index) _selectedIndex++;
    });
  }

  void _reorderCategories(int oldIndex, int newIndex) {
    final draggedIndex = _draggedCategoryId == null
        ? oldIndex
        : _categories.indexWhere((item) => item.id == _draggedCategoryId);
    if (draggedIndex < 0 || draggedIndex >= _categories.length) return;
    if (_categories[draggedIndex].label == 'Estimation') return;
    final safeNewIndex = newIndex.clamp(0, _categories.length - 1).toInt();
    if (draggedIndex == safeNewIndex) return;
    final selectedId =
        _selectedIndex >= 0 && _selectedIndex < _categories.length
        ? _categories[_selectedIndex].id
        : null;
    setState(() {
      final category = _categories.removeAt(draggedIndex);
      _categories.insert(safeNewIndex, category);
      _selectedIndex = selectedId == null
          ? -1
          : _categories.indexWhere((item) => item.id == selectedId);
    });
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
                  child: ReorderableListView.builder(
                    buildDefaultDragHandles: false,
                    padding: HomeOwnerStackedNavLayout.scrollBottomOnly(
                      context,
                      data,
                    ),
                    itemCount: _categories.length,
                    onReorderStart: (index) {
                      if (index >= 0 && index < _categories.length) {
                        _draggedCategoryId = _categories[index].id;
                      }
                    },
                    onReorderEnd: (_) => _draggedCategoryId = null,
                    onReorderItem: _reorderCategories,
                    itemBuilder: (context, index) {
                      final category = _categories[index];
                      return Padding(
                        key: ValueKey(category.id),
                        padding: EdgeInsets.only(bottom: data.sy(10)),
                        child: _BuildCategoryCard(
                          data: data,
                          item: category,
                          selected: index == _selectedIndex,
                          reorderIndex: index,
                          onRename: () => _renameCategory(index),
                          onDuplicate: () => _duplicateCategory(index),
                          onTap: () {
                            setState(() => _selectedIndex = index);
                            Navigator.of(context).pop(
                              HomeownerBuildCategorySelection(
                                category: category.label,
                                mode: widget.mode,
                              ),
                            );
                          },
                        ),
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

class _GlassRenameDialog extends StatelessWidget {
  const _GlassRenameDialog({
    required this.initialName,
    required this.imageAsset,
    required this.accentColor,
    required this.onChanged,
    required this.onCancel,
    required this.onSave,
  });

  final String initialName;
  final String imageAsset;
  final Color accentColor;
  final ValueChanged<String> onChanged;
  final VoidCallback onCancel;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Dialog(
      elevation: 0,
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 26),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Container(
            padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: isDark
                    ? [const Color(0xE62A332F), const Color(0xD91B2420)]
                    : [
                        Colors.white.withValues(alpha: 0.90),
                        const Color(0xFFE8F6EF).withValues(alpha: 0.82),
                      ],
              ),
              borderRadius: BorderRadius.circular(26),
              border: Border.all(
                color: Colors.white.withValues(alpha: isDark ? 0.16 : 0.72),
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primaryGrEnd.withValues(alpha: 0.22),
                  blurRadius: 34,
                  offset: const Offset(0, 16),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: 92,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(
                        width: 88,
                        height: 88,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              accentColor.withValues(alpha: 0.24),
                              accentColor.withValues(alpha: 0.04),
                            ],
                          ),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.5),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: accentColor.withValues(alpha: 0.25),
                              blurRadius: 24,
                            ),
                          ],
                        ),
                        child: Image.asset(
                          imageAsset,
                          fit: BoxFit.contain,
                          filterQuality: FilterQuality.high,
                        ),
                      ),
                      Positioned(
                        right: 0,
                        top: 0,
                        child: Material(
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.08)
                              : Colors.white.withValues(alpha: 0.7),
                          shape: const CircleBorder(),
                          child: InkWell(
                            onTap: onCancel,
                            customBorder: const CircleBorder(),
                            child: const SizedBox(
                              width: 36,
                              height: 36,
                              child: Icon(Icons.close_rounded, size: 19),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: accentColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: Text(
                      'EDIT CATEGORY',
                      style: TextStyle(
                        color: accentColor,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Give it a new name',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'Make this category easier to recognize.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: isDark
                        ? AppColors.darkMutedText
                        : AppColors.mutedText,
                    fontSize: 12.5,
                  ),
                ),
                const SizedBox(height: 20),
                TextFormField(
                  initialValue: initialName,
                  autofocus: true,
                  textInputAction: TextInputAction.done,
                  onChanged: onChanged,
                  decoration: InputDecoration(
                    labelText: 'New category name',
                    prefixIcon: Icon(
                      Icons.edit_note_rounded,
                      color: accentColor,
                    ),
                    filled: true,
                    fillColor: isDark
                        ? Colors.black.withValues(alpha: 0.18)
                        : Colors.white.withValues(alpha: 0.64),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(15),
                      borderSide: BorderSide(
                        color: accentColor.withValues(alpha: 0.28),
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(15),
                      borderSide: BorderSide(
                        color: accentColor.withValues(alpha: 0.22),
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(15),
                      borderSide: BorderSide(color: accentColor, width: 1.6),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 48,
                        child: OutlinedButton(
                          onPressed: onCancel,
                          style: OutlinedButton.styleFrom(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: const Text('Cancel'),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: SizedBox(
                        height: 48,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: AppColors.primaryGrGradient,
                            borderRadius: BorderRadius.circular(14),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.primaryGrEnd.withValues(
                                  alpha: 0.30,
                                ),
                                blurRadius: 16,
                                offset: const Offset(0, 7),
                              ),
                            ],
                          ),
                          child: TextButton.icon(
                            onPressed: onSave,
                            icon: const Icon(
                              Icons.check_rounded,
                              color: Colors.white,
                            ),
                            label: const Text(
                              'Save name',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BuildCategoryCard extends StatelessWidget {
  const _BuildCategoryCard({
    required this.data,
    required this.item,
    required this.selected,
    required this.reorderIndex,
    required this.onRename,
    required this.onDuplicate,
    required this.onTap,
  });

  final ResponsivePageData data;
  final _BuildCategoryItem item;
  final bool selected;
  final int reorderIndex;
  final VoidCallback onRename;
  final VoidCallback onDuplicate;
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
        padding: EdgeInsets.fromLTRB(data.sx(18), data.sy(16), 0, data.sy(16)),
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
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (item.label != 'Estimation')
                  _CategoryAction(
                    tooltip: 'Rename',
                    icon: Icons.edit_rounded,
                    color: selected ? Colors.white : item.color,
                    onTap: onRename,
                  ),
                _CategoryAction(
                  tooltip: 'Duplicate',
                  icon: Icons.content_copy_rounded,
                  color: selected ? Colors.white : item.color,
                  onTap: onDuplicate,
                ),
              ],
            ),
            if (item.label != 'Estimation')
              ReorderableDragStartListener(
                index: reorderIndex,
                child: Tooltip(
                  message: 'Hold and drag to reorder',
                  child: Align(
                    alignment: Alignment.topRight,
                    child: SizedBox(
                      width: data.sr(42),
                      height: data.sr(64),
                      child: Icon(
                        Icons.drag_indicator_rounded,
                        color: selected
                            ? Colors.white
                            : (isDark
                                  ? AppColors.darkMutedText
                                  : AppColors.mutedText),
                      ),
                    ),
                  ),
                ),
              )
            else
              SizedBox(width: data.sr(36)),
          ],
        ),
      ),
    );
  }
}

class _CategoryAction extends StatelessWidget {
  const _CategoryAction({
    required this.tooltip,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String tooltip;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkResponse(
        onTap: onTap,
        radius: 18,
        child: SizedBox(
          width: 32,
          height: 30,
          child: Icon(icon, size: 16, color: color),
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
    this.instanceId,
  });

  final String label;
  final String description;
  final String imageAsset;
  final IconData icon;
  final Color color;
  final String? instanceId;

  String get id => instanceId ?? label;

  _BuildCategoryItem copyWith({String? id, String? label}) {
    return _BuildCategoryItem(
      label: label ?? this.label,
      description: description,
      imageAsset: imageAsset,
      icon: icon,
      color: color,
      instanceId: id ?? instanceId,
    );
  }
}
