import 'package:go_router/go_router.dart';
import 'dart:async';
import 'package:app/core/router/app_router.dart';
import 'package:app/core/di/injector.dart';
import 'package:app/core/home_owner/estimate_folder_icons.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/estimates/shared/domain/entities/estimate_route_payloads.dart';
import 'package:app/features/estimates/shared/presentation/cubit/saved_estimates_cubit.dart';
import 'package:app/features/inspiration_gallery/application/usecases/watch_inspiration_wishlist_usecase.dart';
import 'package:app/features/inspiration_gallery/domain/entities/inspiration_wishlist_state.dart';
import 'package:app/features/shell/presentation/widgets/fabricator_back_title_header_row.dart';
import 'package:app/features/shell/presentation/widgets/fabricator_bottom_nav.dart';
import 'package:app/shared/widgets/responsive_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class FabricatorEstimatesPage extends StatefulWidget {
  const FabricatorEstimatesPage({super.key});

  @override
  State<FabricatorEstimatesPage> createState() =>
      _FabricatorEstimatesPageState();
}

class _FabricatorEstimatesPageState extends State<FabricatorEstimatesPage> {
  final SavedEstimatesCubit _savedEstimatesCubit = getIt<SavedEstimatesCubit>();
  final WatchInspirationWishlistUseCase _watchWishlistUseCase =
      getIt<WatchInspirationWishlistUseCase>();

  bool _showDesigns = false;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  StreamSubscription<InspirationWishlistState>? _wishlistSubscription;
  InspirationWishlistState _wishlistState = const InspirationWishlistState();

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  static const _baseItems = [
    _EstimateData(
      designId: 'residential-project',
      title: 'Residential Project',
      dateText: 'Jan 15, 2024',
      icon: Icons.home_work_outlined,
      isPrimaryTitle: true,
    ),
    _EstimateData(
      designId: 'villa-windows',
      title: 'Villa Windows',
      dateText: 'Jan 15, 2024',
      icon: Icons.folder_rounded,
    ),
    _EstimateData(
      designId: 'office-renovation',
      title: 'Office Renovation',
      dateText: 'Jan 20, 2024',
      icon: Icons.folder_rounded,
    ),
    _EstimateData(
      designId: 'park-landscaping',
      title: 'Park Landscaping',
      dateText: 'Jan 22, 2024',
      icon: Icons.folder_rounded,
    ),
    _EstimateData(
      designId: 'shopping-mall',
      title: 'Shopping Mall',
      dateText: 'Jan 25, 2024',
      icon: Icons.folder_rounded,
    ),
    _EstimateData(
      designId: 'commercial-building',
      title: 'Commercial Building',
      dateText: 'Jan 15, 2024',
      icon: Icons.apartment_rounded,
      isPrimaryTitle: true,
    ),
  ];

  static const _designItems = [
    _DesignData(title: 'Residential Project'),
    _DesignData(title: 'Villa Windows'),
    _DesignData(title: 'Office Renovation'),
    _DesignData(title: 'Park Landscaping'),
  ];

  void _onWishlistChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void initState() {
    super.initState();
    _wishlistSubscription = _watchWishlistUseCase.call().listen((state) {
      _wishlistState = state;
      _onWishlistChanged();
    });
    _savedEstimatesCubit.clearGlow();
  }

  @override
  void dispose() {
    _wishlistSubscription?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SavedEstimatesCubit, SavedEstimatesCubitState>(
      bloc: _savedEstimatesCubit,
      builder: (context, savedState) {
        final isDark = AppColors.isDark(context);
        return ResponsivePage(
          designWidth: _designWidth,
          designHeight: _designHeight,
          backgroundColor: AppColors.pageBackground(context),
          statusBarForegroundColor: isDark ? Colors.white : Colors.black,
          builder: (context, data) {
            final bottomNavHeight = data.fabricatorBottomNavOuterHeight;
            final normalizedQuery = _searchQuery.trim().toLowerCase();
            final savedEstimates = savedState.estimates
                .map(
                  (item) => _EstimateData(
                    designId: item.designId,
                    title: item.title,
                    dateText: item.dateText,
                    icon: EstimateFolderIcons.iconForId(item.folderIconId),
                  ),
                )
                .toList();
            final allEstimates = <_EstimateData>[
              ...savedEstimates,
              ..._baseItems,
            ];
            final filteredEstimates = allEstimates
                .where(
                  (item) => item.title.toLowerCase().contains(normalizedQuery),
                )
                .toList();
            final wishlistDesigns = _wishlistState.savedDesigns.entries
                .map((entry) => _DesignData(title: entry.value))
                .toList();
            final allDesigns = [
              ...wishlistDesigns,
              ..._designItems.where(
                (baseItem) =>
                    !wishlistDesigns.any((w) => w.title == baseItem.title),
              ),
            ];
            final filteredDesigns = allDesigns
                .where(
                  (item) => item.title.toLowerCase().contains(normalizedQuery),
                )
                .toList();
            return Stack(
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(0, data.sy(59), 0, 0),
                  child: Column(
                    children: [
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: data.sx(16)),
                        child: _buildTopBar(context, data),
                      ),
                      SizedBox(height: data.sy(16)),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: data.sx(16)),
                        child: Container(
                          decoration: BoxDecoration(
                            color: AppColors.softSurfaceFor(context),
                            borderRadius: BorderRadius.circular(data.sr(14)),
                          ),
                          padding: EdgeInsets.all(data.sr(3)),
                          child: Row(
                            children: [
                              Expanded(
                                child: Container(
                                  height: data.sy(42).clamp(38.0, 44.0),
                                  decoration: BoxDecoration(
                                    gradient: _showDesigns
                                        ? null
                                        : AppColors.primaryGrGradient,
                                    borderRadius: BorderRadius.circular(
                                      data.sr(12),
                                    ),
                                  ),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(
                                      data.sr(12),
                                    ),
                                    onTap: () =>
                                        setState(() => _showDesigns = false),
                                    child: Center(
                                      child: Text(
                                        'My Estimates',
                                        style: TextStyle(
                                          color: _showDesigns
                                              ? AppColors.textFor(context)
                                              : Colors.white,
                                          fontSize: data
                                              .sp(14)
                                              .clamp(12.0, 14.0),
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Container(
                                  height: data.sy(42).clamp(38.0, 44.0),
                                  decoration: BoxDecoration(
                                    gradient: _showDesigns
                                        ? AppColors.primaryGrGradient
                                        : null,
                                    borderRadius: BorderRadius.circular(
                                      data.sr(12),
                                    ),
                                  ),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(
                                      data.sr(12),
                                    ),
                                    onTap: () =>
                                        setState(() => _showDesigns = true),
                                    child: Center(
                                      child: Text(
                                        'My Designs',
                                        style: TextStyle(
                                          color: _showDesigns
                                              ? Colors.white
                                              : AppColors.textFor(context),
                                          fontSize: data
                                              .sp(14)
                                              .clamp(12.0, 14.0),
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      SizedBox(height: data.sy(10)),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: data.sx(16)),
                        child: Container(
                          height: data.sy(49).clamp(46.0, 52.0),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceFor(context),
                            borderRadius: BorderRadius.circular(data.sr(41)),
                            border: Border.all(
                              color: AppColors.borderFor(context),
                            ),
                          ),
                          padding: EdgeInsets.symmetric(
                            horizontal: data.sx(14),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.search_rounded,
                                color: AppColors.mutedFor(context),
                                size: data.sr(20),
                              ),
                              SizedBox(width: data.sx(6)),
                              Expanded(
                                child: TextField(
                                  controller: _searchController,
                                  onChanged: (value) =>
                                      setState(() => _searchQuery = value),
                                  decoration: InputDecoration(
                                    hintText: 'Search Estimates...',
                                    hintStyle: TextStyle(
                                      color: AppColors.mutedFor(context),
                                      fontSize: data.sp(14).clamp(12.0, 14.0),
                                      fontWeight: FontWeight.w400,
                                    ),
                                    border: InputBorder.none,
                                    isDense: true,
                                  ),
                                  style: TextStyle(
                                    color: AppColors.textFor(context),
                                    fontSize: data.sp(14).clamp(12.0, 14.0),
                                    fontWeight: FontWeight.w400,
                                  ),
                                ),
                              ),
                              Icon(
                                Icons.tune_rounded,
                                color: AppColors.mutedFor(context),
                                size: data.sr(18),
                              ),
                            ],
                          ),
                        ),
                      ),
                      SizedBox(height: data.sy(14)),
                      Expanded(
                        child: _showDesigns
                            ? (filteredDesigns.isEmpty
                                  ? _EmptySearchState(data: data)
                                  : _DesignsGrid(
                                      data: data,
                                      items: filteredDesigns,
                                      bottomInset:
                                          bottomNavHeight + data.sy(10),
                                    ))
                            : (filteredEstimates.isEmpty
                                  ? _EmptySearchState(data: data)
                                  : ListView.separated(
                                      physics: const ClampingScrollPhysics(),
                                      padding: EdgeInsets.fromLTRB(
                                        data.sx(16),
                                        data.sy(2),
                                        data.sx(16),
                                        bottomNavHeight + data.sy(10),
                                      ),
                                      itemCount: filteredEstimates.length,
                                      separatorBuilder: (_, _) =>
                                          SizedBox(height: data.sy(12)),
                                      itemBuilder: (context, index) =>
                                          _EstimateCard(
                                            data: data,
                                            item: filteredEstimates[index],
                                            onView: () => context.pushNamed(
                                              AppRouter
                                                  .fabricatorEstimatePreview,
                                              extra:
                                                  EstimatePreviewRoutePayload(
                                                    designId:
                                                        filteredEstimates[index]
                                                            .designId,
                                                    title:
                                                        filteredEstimates[index]
                                                            .title,
                                                    dateText:
                                                        filteredEstimates[index]
                                                            .dateText,
                                                  ),
                                            ),
                                          ),
                                    )),
                      ),
                    ],
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: FabricatorBottomNav(
                    data: data,
                    activeTab: FabricatorNavTab.estimates,
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildTopBar(BuildContext context, ResponsivePageData data) {
    return FabricatorBackTitleHeaderRow(
      data: data,
      title: _showDesigns ? 'My Designs' : 'My Estimates',
      onBack: () {
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
          return;
        }
        context.goNamed(AppRouter.fabricatorInterface);
      },
    );
  }
}

class _DesignsGrid extends StatelessWidget {
  const _DesignsGrid({
    required this.data,
    required this.items,
    required this.bottomInset,
  });

  final ResponsivePageData data;
  final List<_DesignData> items;
  final double bottomInset;

  @override
  Widget build(BuildContext context) {
    final leftItems = <_DesignData>[];
    final rightItems = <_DesignData>[];
    for (int i = 0; i < items.length; i++) {
      if (i.isEven) {
        leftItems.add(items[i]);
      } else {
        rightItems.add(items[i]);
      }
    }
    return SingleChildScrollView(
      physics: const ClampingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        data.sx(16),
        data.sy(4),
        data.sx(16),
        bottomInset,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              children: List.generate(leftItems.length, (index) {
                return Padding(
                  padding: EdgeInsets.only(
                    bottom: index == leftItems.length - 1 ? 0 : data.sy(16),
                  ),
                  child: _DesignCard(
                    data: data,
                    height: index == 0
                        ? data.sy(252).clamp(220.0, 265.0)
                        : data.sy(220).clamp(196.0, 235.0),
                  ),
                );
              }),
            ),
          ),
          SizedBox(width: data.sx(12)),
          Expanded(
            child: Column(
              children: List.generate(rightItems.length, (index) {
                return Padding(
                  padding: EdgeInsets.only(
                    bottom: index == rightItems.length - 1 ? 0 : data.sy(16),
                  ),
                  child: _DesignCard(
                    data: data,
                    height: index == 0
                        ? data.sy(317).clamp(270.0, 332.0)
                        : data.sy(252).clamp(220.0, 265.0),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptySearchState extends StatelessWidget {
  const _EmptySearchState({required this.data});

  final ResponsivePageData data;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        'No matching results',
        style: TextStyle(
          color: AppColors.mutedFor(context),
          fontSize: data.sp(14).clamp(12.0, 14.0),
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

class _DesignCard extends StatelessWidget {
  const _DesignCard({required this.data, required this.height});

  final ResponsivePageData data;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(data.sr(12)),
        image: const DecorationImage(
          image: AssetImage('assets/images/fabricator_estimate_slide_a.png'),
          fit: BoxFit.cover,
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            top: data.sy(6),
            right: data.sx(6),
            child: SizedBox(
              width: data.sr(24),
              height: data.sr(24),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Icon(Icons.favorite, color: Colors.white, size: data.sr(22)),
                  Icon(
                    Icons.favorite,
                    color: const Color(0xFFD86A7A),
                    size: data.sr(16),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EstimateCard extends StatelessWidget {
  const _EstimateCard({
    required this.data,
    required this.item,
    required this.onView,
  });

  final ResponsivePageData data;
  final _EstimateData item;
  final VoidCallback onView;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(data.sr(13)),
      decoration: BoxDecoration(
        color: AppColors.surfaceFor(context),
        borderRadius: BorderRadius.circular(data.sr(14)),
        border: Border.all(color: AppColors.borderFor(context)),
      ),
      child: Row(
        children: [
          Container(
            width: data.sr(48),
            height: data.sr(48),
            decoration: BoxDecoration(
              color: AppColors.elevatedSurfaceFor(context),
              borderRadius: BorderRadius.circular(data.sr(10)),
            ),
            child: Icon(
              item.icon,
              color: const Color(0xFF4C8F70),
              size: data.sr(22),
            ),
          ),
          SizedBox(width: data.sx(12)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  style: TextStyle(
                    color: item.isPrimaryTitle
                        ? AppColors.textFor(context)
                        : AppColors.textFor(context),
                    fontSize: data.sp(14).clamp(12.0, 14.0),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: data.sy(2)),
                Text(
                  item.dateText,
                  style: TextStyle(
                    color: AppColors.mutedFor(context),
                    fontSize: data.sp(10).clamp(9.0, 10.0),
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
          InkWell(
            onTap: onView,
            borderRadius: BorderRadius.circular(data.sr(8)),
            child: Container(
              height: data.sy(30).clamp(28.0, 32.0),
              padding: EdgeInsets.symmetric(horizontal: data.sx(10)),
              decoration: BoxDecoration(
                gradient: AppColors.primaryGrGradient,
                borderRadius: BorderRadius.circular(data.sr(8)),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.remove_red_eye_outlined,
                    color: Colors.white,
                    size: data.sr(14),
                  ),
                  SizedBox(width: data.sx(4)),
                  Text(
                    'View',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: data.sp(12).clamp(10.0, 12.0),
                      fontWeight: FontWeight.w500,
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
}

class _EstimateData {
  const _EstimateData({
    required this.designId,
    required this.title,
    required this.dateText,
    required this.icon,
    this.isPrimaryTitle = false,
  });

  final String designId;
  final String title;
  final String dateText;
  final IconData icon;
  final bool isPrimaryTitle;
}

class _DesignData {
  const _DesignData({required this.title});

  final String title;
}
