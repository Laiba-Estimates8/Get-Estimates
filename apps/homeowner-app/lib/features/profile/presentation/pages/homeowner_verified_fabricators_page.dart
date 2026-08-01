import 'dart:math' as math;

import 'package:app/app/router/app_router.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/shell/data/support/homeowner_dashboard_support.dart';
import 'package:app/features/shell/presentation/widgets/home_owner_bottom_nav.dart';
import 'package:app/shared/presentation/responsive_page.dart';
import 'package:app/shared/widgets/animated_story_ring.dart';
import 'package:app/shared/widgets/firestore_image.dart';
import 'package:app/shared/widgets/home_owner_back_title_header_row.dart';
import 'package:flutter/material.dart';

class HomeownerVerifiedFabricatorsPage extends StatefulWidget {
  const HomeownerVerifiedFabricatorsPage({super.key});

  @override
  State<HomeownerVerifiedFabricatorsPage> createState() =>
      _HomeownerVerifiedFabricatorsPageState();
}

class _HomeownerVerifiedFabricatorsPageState
    extends State<HomeownerVerifiedFabricatorsPage> {
  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  final _searchController = TextEditingController();
  final _support = HomeownerDashboardSupport();
  late final Stream<List<HomeownerVerifiedFabricatorRecord>> _fabricatorsStream;
  String _selectedCategoryKey = '';

  @override
  void initState() {
    super.initState();
    _fabricatorsStream = _support.watchVerifiedFabricators(
      maximumResults: null,
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _categoryKey(HomeownerVerifiedFabricatorRecord fabricator) {
    final code = fabricator.workCategoryCode.trim().toUpperCase();
    if (code.isNotEmpty) return code;
    return fabricator.workCategoryLabel.trim().toLowerCase();
  }

  List<HomeownerVerifiedFabricatorRecord> _filteredRecords(
    List<HomeownerVerifiedFabricatorRecord> records,
  ) {
    final query = _searchController.text.trim().toLowerCase();
    return records
        .where((fabricator) {
          if (_selectedCategoryKey.isNotEmpty &&
              _categoryKey(fabricator) != _selectedCategoryKey) {
            return false;
          }
          if (query.isEmpty) return true;
          return fabricator.name.toLowerCase().contains(query) ||
              fabricator.companyName.toLowerCase().contains(query) ||
              fabricator.workCategoryLabel.toLowerCase().contains(query);
        })
        .toList(growable: false);
  }

  Map<String, String> _availableCategories(
    List<HomeownerVerifiedFabricatorRecord> records,
  ) {
    final categories = <String, String>{};
    for (final fabricator in records) {
      final key = _categoryKey(fabricator);
      final label = fabricator.workCategoryLabel.trim();
      if (key.isNotEmpty && label.isNotEmpty) categories[key] = label;
    }
    return Map.fromEntries(
      categories.entries.toList()..sort((a, b) => a.value.compareTo(b.value)),
    );
  }

  void _goBack(BuildContext context) {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
      return;
    }
    AppRouter.go(context, AppRouter.homeOwnerInterface);
  }

  void _openProfile(
    BuildContext context,
    HomeownerVerifiedFabricatorRecord fabricator,
  ) {
    AppRouter.push(
      context,
      AppRouter.homeOwnerFabricatorProfile,
      arguments: {
        'vendorId': fabricator.vendorId,
        'vendorName': fabricator.name,
        'companyName': fabricator.companyName,
        'avatarUrl': fabricator.avatarUrl,
      },
    );
  }

  void _openStatus(
    BuildContext context,
    HomeownerVerifiedFabricatorRecord fabricator,
  ) {
    AppRouter.push(
      context,
      AppRouter.homeOwnerFabricatorProfile,
      arguments: {
        'vendorId': fabricator.vendorId,
        'vendorName': fabricator.name,
        'companyName': fabricator.companyName,
        'avatarUrl': fabricator.avatarUrl,
        'openStoryOnLoad': true,
      },
    );
  }

  Future<void> _showCategoryFilters(
    BuildContext context,
    ResponsivePageData data,
    Map<String, String> categories,
  ) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return SafeArea(
          top: false,
          child: Container(
            padding: EdgeInsets.fromLTRB(
              data.sx(20),
              data.sy(12),
              data.sx(20),
              data.sy(24),
            ),
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkSurface : Colors.white,
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(data.sr(24)),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: data.sx(42),
                    height: data.sy(4),
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.darkBorder
                          : const Color(0xFFD5DEDA),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                SizedBox(height: data.sy(20)),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Working Category',
                        style: TextStyle(
                          color: isDark
                              ? AppColors.darkText
                              : const Color(0xFF111827),
                          fontSize: data.sp(18).clamp(16.0, 20.0),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (_selectedCategoryKey.isNotEmpty)
                      TextButton(
                        onPressed: () {
                          setState(() => _selectedCategoryKey = '');
                          Navigator.of(sheetContext).pop();
                        },
                        child: const Text('Clear'),
                      ),
                  ],
                ),
                SizedBox(height: data.sy(12)),
                Wrap(
                  spacing: data.sx(8),
                  runSpacing: data.sy(8),
                  children: [
                    _categoryChip(
                      sheetContext,
                      data,
                      keyValue: '',
                      label: 'All Fabricators',
                    ),
                    for (final entry in categories.entries)
                      _categoryChip(
                        sheetContext,
                        data,
                        keyValue: entry.key,
                        label: entry.value,
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _categoryChip(
    BuildContext sheetContext,
    ResponsivePageData data, {
    required String keyValue,
    required String label,
  }) {
    final selected = _selectedCategoryKey == keyValue;
    return ChoiceChip(
      selected: selected,
      label: Text(label),
      showCheckmark: false,
      selectedColor: AppColors.primaryGrStart,
      backgroundColor: Theme.of(sheetContext).brightness == Brightness.dark
          ? AppColors.darkSurfaceElevated
          : const Color(0xFFF1F5F3),
      side: BorderSide(
        color: selected ? AppColors.primaryGrStart : const Color(0xFFDDE5E1),
      ),
      labelStyle: TextStyle(
        color: selected
            ? Colors.white
            : Theme.of(sheetContext).brightness == Brightness.dark
            ? AppColors.darkText
            : const Color(0xFF334155),
        fontSize: data.sp(12).clamp(11.0, 13.0),
        fontWeight: FontWeight.w600,
      ),
      onSelected: (_) {
        setState(() => _selectedCategoryKey = keyValue);
        Navigator.of(sheetContext).pop();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return ResponsivePage(
      designWidth: _designWidth,
      designHeight: _designHeight,
      resizeToAvoidBottomInset: true,
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark
            ? AppColors.darkBackground
            : AppColors.background,
      ),
      builder: (context, data) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final pageColor = isDark
            ? AppColors.darkBackground
            : AppColors.background;
        final horizontal = data.sx(16).clamp(14.0, 24.0);
        return StreamBuilder<List<HomeownerVerifiedFabricatorRecord>>(
          stream: _fabricatorsStream,
          builder: (context, snapshot) {
            final records =
                snapshot.data ?? const <HomeownerVerifiedFabricatorRecord>[];
            final categories = _availableCategories(records);
            final filtered = _filteredRecords(records);
            return Stack(
              children: [
                Positioned.fill(
                  child: ColoredBox(
                    color: pageColor,
                    child: Column(
                      children: [
                        Padding(
                          padding: EdgeInsets.fromLTRB(
                            horizontal,
                            data.sy(59),
                            horizontal,
                            0,
                          ),
                          child: HomeOwnerBackTitleHeaderRow(
                            data: data,
                            title: 'Verified Fabricators',
                            foregroundColor: isDark
                                ? AppColors.darkText
                                : const Color(0xFF17172D),
                            onBack: () => _goBack(context),
                          ),
                        ),
                        SizedBox(height: data.sy(20)),
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: horizontal),
                          child: _searchBar(
                            context,
                            data,
                            categories,
                            isDark: isDark,
                          ),
                        ),
                        SizedBox(height: data.sy(12)),
                        Expanded(
                          child:
                              snapshot.connectionState ==
                                      ConnectionState.waiting &&
                                  records.isEmpty
                              ? _loadingGrid(data, isDark)
                              : filtered.isEmpty
                              ? _emptyState(data, isDark)
                              : _fabricatorGrid(context, data, filtered),
                        ),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: HomeOwnerBottomNav(
                    data: data,
                    activeTab: HomeOwnerNavTab.home,
                    disableActiveState: true,
                    useViewPaddingBottomInset: true,
                    onTabSelected: (index) =>
                        HomeOwnerBottomNav.navigateToDashboardTab(
                          context,
                          index,
                        ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _searchBar(
    BuildContext context,
    ResponsivePageData data,
    Map<String, String> categories, {
    required bool isDark,
  }) {
    return Container(
      height: data.sy(49).clamp(46.0, 52.0),
      padding: EdgeInsets.symmetric(horizontal: data.sx(14)),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF3C3C3C) : Colors.white,
        borderRadius: BorderRadius.circular(data.sr(41)),
        border: Border.all(
          color: isDark ? Colors.transparent : const Color(0xFFD7D7D7),
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.search_rounded,
            color: isDark ? AppColors.darkMutedText : const Color(0xFF9CA3AF),
            size: data.sr(18),
          ),
          SizedBox(width: data.sx(6)),
          Expanded(
            child: TextField(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Search Fabricators...',
                hintStyle: TextStyle(
                  color: isDark
                      ? AppColors.darkMutedText
                      : const Color(0xFF9CA3AF),
                  fontSize: data.sp(14).clamp(12.0, 14.0),
                ),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                isDense: true,
              ),
              style: TextStyle(
                color: isDark ? AppColors.darkText : const Color(0xFF3E3E3E),
                fontSize: data.sp(14).clamp(12.0, 14.0),
              ),
            ),
          ),
          InkWell(
            onTap: () => _showCategoryFilters(context, data, categories),
            borderRadius: BorderRadius.circular(data.sr(8)),
            child: Padding(
              padding: EdgeInsets.all(data.sr(5)),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(
                    Icons.tune_rounded,
                    color: _selectedCategoryKey.isNotEmpty
                        ? AppColors.primaryGrStart
                        : isDark
                        ? AppColors.darkMutedText
                        : const Color(0xFF8B96A5),
                    size: data.sr(20),
                  ),
                  if (_selectedCategoryKey.isNotEmpty)
                    Positioned(
                      right: -2,
                      top: -2,
                      child: Container(
                        width: data.sr(7),
                        height: data.sr(7),
                        decoration: const BoxDecoration(
                          color: AppColors.primaryGrStart,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _fabricatorGrid(
    BuildContext context,
    ResponsivePageData data,
    List<HomeownerVerifiedFabricatorRecord> records,
  ) {
    final gap = data.sx(10).clamp(8.0, 12.0);
    final cardHorizontal = _directoryFabricatorHorizontalPadding(data);
    final cardSize = _directoryFabricatorCardSize(data, cardHorizontal, gap);
    return SingleChildScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: EdgeInsets.fromLTRB(
        cardHorizontal,
        0,
        cardHorizontal,
        data.homeOwnerShellNavOverlayHeight(context) + data.sy(12),
      ),
      child: SizedBox(
        width: double.infinity,
        child: Wrap(
          alignment: WrapAlignment.start,
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final fabricator in records)
              _DirectoryFabricatorCard(
                data: data,
                fabricator: fabricator,
                width: cardSize.width,
                height: cardSize.height,
                onOpenStatus: () => _openStatus(context, fabricator),
                onOpenProfile: () => _openProfile(context, fabricator),
              ),
          ],
        ),
      ),
    );
  }

  Widget _loadingGrid(ResponsivePageData data, bool isDark) {
    final gap = data.sx(10).clamp(8.0, 12.0);
    final cardHorizontal = _directoryFabricatorHorizontalPadding(data);
    final cardSize = _directoryFabricatorCardSize(data, cardHorizontal, gap);
    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.symmetric(horizontal: cardHorizontal),
      child: SizedBox(
        width: double.infinity,
        child: Wrap(
          alignment: WrapAlignment.start,
          spacing: gap,
          runSpacing: gap,
          children: [
            for (var index = 0; index < 6; index++)
              SizedBox(
                width: cardSize.width,
                height: cardSize.height,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: isDark
                        ? AppColors.darkSurfaceElevated
                        : const Color(0xFFE9EFEC),
                    borderRadius: BorderRadius.circular(data.sr(20)),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  double _directoryFabricatorHorizontalPadding(ResponsivePageData data) {
    final isTablet = data.width >= 700;
    final contentMaxWidth = (data.width * (isTablet ? 0.9 : 1.0)).clamp(
      320.0,
      920.0,
    );
    return isTablet
        ? ((data.width - contentMaxWidth) / 2).clamp(24.0, 72.0).toDouble()
        : data.sx(16).clamp(16.0, 20.0).toDouble();
  }

  Size _directoryFabricatorCardSize(
    ResponsivePageData data,
    double horizontalPadding,
    double gap,
  ) {
    final availableWidth = (data.width - (horizontalPadding * 2) - gap).clamp(
      1.0,
      double.infinity,
    );
    final width = (availableWidth / 2).clamp(132.0, 178.0);
    final height = (width * 1.18).clamp(156.0, 210.0);
    return Size(width, height);
  }

  Widget _emptyState(ResponsivePageData data, bool isDark) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(data.sx(24)),
        child: Text(
          _searchController.text.trim().isNotEmpty ||
                  _selectedCategoryKey.isNotEmpty
              ? 'No verified fabricators match your filters.'
              : 'Verified fabricators will appear here soon.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: isDark ? AppColors.darkMutedText : const Color(0xFF64748B),
            fontSize: data.sp(14).clamp(13.0, 16.0),
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

class _DirectoryFabricatorCard extends StatelessWidget {
  const _DirectoryFabricatorCard({
    required this.data,
    required this.fabricator,
    required this.width,
    required this.height,
    required this.onOpenStatus,
    required this.onOpenProfile,
  });

  final ResponsivePageData data;
  final HomeownerVerifiedFabricatorRecord fabricator;
  final double width;
  final double height;
  final VoidCallback onOpenStatus;
  final VoidCallback onOpenProfile;

  @override
  Widget build(BuildContext context) {
    final radius = data.sr(20).clamp(16.0, 24.0);
    final content = _cardContent(context, radius);
    if (fabricator.hasActiveStory) {
      return _tappableCard(
        child: AnimatedStoryRing(
          side: width,
          width: width,
          height: height,
          radius: radius,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(math.max(0, radius - 4)),
            child: content,
          ),
        ),
      );
    }
    return _tappableCard(
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: const Color(0xFFF0F5F3),
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(color: const Color(0xFFE0E3E1)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x12000000),
              blurRadius: 4,
              offset: Offset(0, 2),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: content,
      ),
    );
  }

  Widget _tappableCard({required Widget child}) {
    return Semantics(
      button: true,
      label: 'View ${fabricator.name} status',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(data.sr(20).clamp(16.0, 24.0)),
          onTap: onOpenStatus,
          child: child,
        ),
      ),
    );
  }

  Widget _profileButton() {
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onOpenProfile,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: data.sx(10).clamp(8.0, 12.0),
          vertical: data.sy(6).clamp(5.0, 7.0),
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.person_rounded,
              size: data.sr(14).clamp(13.0, 15.0),
              color: const Color(0xFF111827),
            ),
            SizedBox(width: data.sx(4)),
            Text(
              'Profile',
              style: TextStyle(
                color: const Color(0xFF111827),
                fontSize: data.sp(11).clamp(10.0, 12.0),
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _cardContent(BuildContext context, double radius) {
    final devicePixelRatio = MediaQuery.devicePixelRatioOf(context);
    final cacheWidth = (width * devicePixelRatio).round();
    final cacheHeight = (height * devicePixelRatio).round();
    return Stack(
      fit: StackFit.expand,
      children: [
        FirestoreImage(
          uri: fabricator.avatarUrl,
          fit: BoxFit.cover,
          memCacheWidth: cacheWidth,
          memCacheHeight: cacheHeight,
          placeholder: _avatarFallback(),
          progressPlaceholder: const ColoredBox(color: Color(0xFFE9EFEC)),
        ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x05000000), Color(0x05000000), Color(0x99000000)],
              stops: [0, 0.45, 1],
            ),
          ),
        ),
        Positioned(
          left: data.sx(10).clamp(8.0, 12.0),
          right: data.sx(10).clamp(8.0, 12.0),
          bottom: data.sy(10).clamp(8.0, 12.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      fabricator.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: data.sp(13).clamp(12.0, 14.0),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  SizedBox(width: data.sx(4)),
                  const Icon(
                    Icons.verified_rounded,
                    size: 15,
                    color: Color(0xFF37D67A),
                  ),
                ],
              ),
              if (fabricator.companyName.isNotEmpty) ...[
                SizedBox(height: data.sy(2)),
                Text(
                  fabricator.companyName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: const Color(0xFFE8F0EA),
                    fontSize: data.sp(10).clamp(9.0, 11.0),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
              SizedBox(height: data.sy(8).clamp(6.0, 9.0)),
              Align(alignment: Alignment.centerRight, child: _profileButton()),
            ],
          ),
        ),
      ],
    );
  }

  Widget _avatarFallback() {
    final initial = fabricator.name.trim().isEmpty
        ? 'F'
        : fabricator.name.trim()[0].toUpperCase();
    return ColoredBox(
      color: const Color(0xFFE7F0EB),
      child: Center(
        child: Text(
          initial,
          style: TextStyle(
            color: AppColors.primaryGrStart,
            fontSize: data.sp(34).clamp(26.0, 38.0),
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}
