import 'package:app/app/router/app_router.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/shell/data/support/homeowner_dashboard_support.dart';
import 'package:app/features/shell/presentation/widgets/home_owner_bottom_nav.dart';
import 'package:app/shared/presentation/responsive_page.dart';
import 'package:app/shared/widgets/firestore_image.dart';
import 'package:app/shared/widgets/home_owner_back_title_header_row.dart';
import 'package:flutter/material.dart';

class HomeownerDesignersPage extends StatefulWidget {
  const HomeownerDesignersPage({super.key});

  @override
  State<HomeownerDesignersPage> createState() => _HomeownerDesignersPageState();
}

class _HomeownerDesignersPageState extends State<HomeownerDesignersPage> {
  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  final _searchController = TextEditingController();
  final _support = HomeownerDashboardSupport();
  late final Stream<List<HomeownerVerifiedArchitectRecord>> _designersStream;
  String _selectedProfession = '';

  @override
  void initState() {
    super.initState();
    _designersStream = _support.watchVerifiedArchitects(maximumResults: null);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<HomeownerVerifiedArchitectRecord> _filtered(
    List<HomeownerVerifiedArchitectRecord> records,
  ) {
    final query = _searchController.text.trim().toLowerCase();
    return records
        .where((designer) {
          if (_selectedProfession.isNotEmpty &&
              designer.role != _selectedProfession) {
            return false;
          }
          return query.isEmpty ||
              designer.name.toLowerCase().contains(query) ||
              designer.role.toLowerCase().contains(query) ||
              designer.bio.toLowerCase().contains(query);
        })
        .toList(growable: false);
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
    HomeownerVerifiedArchitectRecord designer,
  ) {
    AppRouter.push(
      context,
      AppRouter.homeOwnerArchitectProfile,
      arguments: {
        'architectUid': designer.architectUid,
        'architectName': designer.name,
        'avatarUrl': designer.avatarUrl,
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
        final horizontal = data.sx(16).clamp(14.0, 24.0);
        return StreamBuilder<List<HomeownerVerifiedArchitectRecord>>(
          stream: _designersStream,
          builder: (context, snapshot) {
            final records =
                snapshot.data ?? const <HomeownerVerifiedArchitectRecord>[];
            final designers = _filtered(records);
            return Stack(
              children: [
                Positioned.fill(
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
                          title: 'Designers',
                          foregroundColor: isDark
                              ? AppColors.darkText
                              : const Color(0xFF17172D),
                          onBack: () => _goBack(context),
                        ),
                      ),
                      SizedBox(height: data.sy(20)),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: horizontal),
                        child: _searchBar(context, data, isDark),
                      ),
                      SizedBox(height: data.sy(12)),
                      Expanded(
                        child:
                            snapshot.connectionState ==
                                    ConnectionState.waiting &&
                                records.isEmpty
                            ? const Center(child: CircularProgressIndicator())
                            : designers.isEmpty
                            ? Center(
                                child: Text(
                                  snapshot.hasError
                                      ? 'Designers are unavailable right now.'
                                      : 'No designers match your search.',
                                  style: TextStyle(
                                    color: isDark
                                        ? AppColors.darkMutedText
                                        : const Color(0xFF64748B),
                                  ),
                                ),
                              )
                            : GridView.builder(
                                keyboardDismissBehavior:
                                    ScrollViewKeyboardDismissBehavior.onDrag,
                                padding: EdgeInsets.fromLTRB(
                                  horizontal,
                                  0,
                                  horizontal,
                                  data.homeOwnerShellNavOverlayHeight(context) +
                                      data.sy(12),
                                ),
                                gridDelegate:
                                    SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: data.width >= 700 ? 4 : 2,
                                      crossAxisSpacing: data.sx(10),
                                      mainAxisSpacing: data.sy(10),
                                      childAspectRatio: 0.85,
                                    ),
                                itemCount: designers.length,
                                itemBuilder: (context, index) =>
                                    _DesignerDirectoryCard(
                                      data: data,
                                      designer: designers[index],
                                      onTap: () => _openProfile(
                                        context,
                                        designers[index],
                                      ),
                                    ),
                              ),
                      ),
                    ],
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
    bool isDark,
  ) {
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
            color: const Color(0xFF9CA3AF),
            size: data.sr(18),
          ),
          SizedBox(width: data.sx(6)),
          Expanded(
            child: TextField(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                hintText: 'Search Designers...',
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                isDense: true,
              ),
            ),
          ),
          InkWell(
            onTap: () => _showProfessionFilters(context, data),
            borderRadius: BorderRadius.circular(data.sr(8)),
            child: Padding(
              padding: EdgeInsets.all(data.sr(5)),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(
                    Icons.tune_rounded,
                    color: _selectedProfession.isNotEmpty
                        ? AppColors.primaryGrStart
                        : const Color(0xFF8B96A5),
                    size: data.sr(20),
                  ),
                  if (_selectedProfession.isNotEmpty)
                    const Positioned(
                      right: -2,
                      top: -2,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: AppColors.primaryGrStart,
                          shape: BoxShape.circle,
                        ),
                        child: SizedBox.square(dimension: 7),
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

  Future<void> _showProfessionFilters(
    BuildContext context,
    ResponsivePageData data,
  ) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => SafeArea(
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
                    color: const Color(0xFFD5DEDA),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              SizedBox(height: data.sy(20)),
              Text(
                'Profession',
                style: TextStyle(
                  color: isDark ? AppColors.darkText : const Color(0xFF111827),
                  fontSize: data.sp(18).clamp(16.0, 20.0),
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(height: data.sy(12)),
              Wrap(
                spacing: data.sx(8),
                runSpacing: data.sy(8),
                children: [
                  _professionChip(sheetContext, data, '', 'All Designers'),
                  _professionChip(
                    sheetContext,
                    data,
                    'Architect',
                    'Architects',
                  ),
                  _professionChip(
                    sheetContext,
                    data,
                    'Interior Designer',
                    'Interior Designers',
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _professionChip(
    BuildContext sheetContext,
    ResponsivePageData data,
    String value,
    String label,
  ) {
    final selected = _selectedProfession == value;
    return ChoiceChip(
      selected: selected,
      showCheckmark: false,
      label: Text(label),
      selectedColor: AppColors.primaryGrStart,
      labelStyle: TextStyle(
        color: selected ? Colors.white : const Color(0xFF334155),
        fontSize: data.sp(12).clamp(11.0, 13.0),
        fontWeight: FontWeight.w600,
      ),
      onSelected: (_) {
        setState(() => _selectedProfession = value);
        Navigator.of(sheetContext).pop();
      },
    );
  }
}

class _DesignerDirectoryCard extends StatelessWidget {
  const _DesignerDirectoryCard({
    required this.data,
    required this.designer,
    required this.onTap,
  });

  final ResponsivePageData data;
  final HomeownerVerifiedArchitectRecord designer;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'View ${designer.name} ${designer.role} profile',
      child: Material(
        color: const Color(0xFFF0F5F3),
        borderRadius: BorderRadius.circular(data.sr(20)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Stack(
            fit: StackFit.expand,
            children: [
              FirestoreImage(
                uri: designer.avatarUrl,
                fit: BoxFit.cover,
                placeholder: ColoredBox(
                  color: const Color(0xFFE7F0EB),
                  child: Center(
                    child: Text(
                      designer.name.trim().isEmpty
                          ? 'D'
                          : designer.name.trim()[0].toUpperCase(),
                      style: TextStyle(
                        color: AppColors.primaryGrStart,
                        fontSize: data.sp(34).clamp(26.0, 38.0),
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Color(0xAA000000)],
                  ),
                ),
              ),
              Positioned(
                left: data.sx(10),
                right: data.sx(10),
                bottom: data.sy(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            designer.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        SizedBox(width: data.sx(4)),
                        const Icon(
                          Icons.verified_rounded,
                          color: Color(0xFF37D67A),
                          size: 15,
                        ),
                      ],
                    ),
                    Text(
                      designer.role,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Color(0xFFE8F0EA)),
                    ),
                    SizedBox(height: data.sy(8)),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: data.sx(10),
                          vertical: data.sy(6),
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.person_rounded, size: 14),
                            SizedBox(width: 4),
                            Text(
                              'Profile',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
