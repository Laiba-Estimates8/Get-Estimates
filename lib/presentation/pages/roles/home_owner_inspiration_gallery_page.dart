import 'package:app/app/router/app_router.dart';
import 'package:app/core/home_owner/design_wishlist.dart';
import 'package:app/core/navigation/route_args.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/presentation/widgets/home_owner_bottom_nav.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:flutter/material.dart';

class HomeOwnerInspirationGalleryPage extends StatefulWidget {
  const HomeOwnerInspirationGalleryPage({super.key});

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  @override
  State<HomeOwnerInspirationGalleryPage> createState() =>
      _HomeOwnerInspirationGalleryPageState();
}

class _HomeOwnerInspirationGalleryPageState
    extends State<HomeOwnerInspirationGalleryPage> {
  final TextEditingController _searchController = TextEditingController();
  String _activeFilter = 'All';

  static const _filters = [
    'All',
    'Modern',
    'Traditional',
    'French',
    'Sliding',
    'Casement',
    'Arched',
  ];

  static const _items = [
    _GalleryItemData(
      id: 'modern-1',
      title: 'Modern Railing Concept 1',
      height: 116,
      tag: 'Modern',
      imageAsset: 'assets/images/home_owner_estimate_slide_a.png',
    ),
    _GalleryItemData(
      id: 'traditional-1',
      title: 'Traditional Gate Concept 1',
      height: 252,
      tag: 'Traditional',
      imageAsset: 'assets/images/home_owner_estimate_slide_b.png',
    ),
    _GalleryItemData(
      id: 'french-1',
      title: 'French Pattern Concept 1',
      height: 252,
      tag: 'French',
      imageAsset: 'assets/images/home_owner_estimate_slide_c.png',
    ),
    _GalleryItemData(
      id: 'sliding-1',
      title: 'Sliding Gate Concept 1',
      height: 203,
      tag: 'Sliding',
      imageAsset: 'assets/images/home_owner_estimate_slide_a.png',
    ),
    _GalleryItemData(
      id: 'casement-1',
      title: 'Casement Style Concept 1',
      height: 116,
      tag: 'Casement',
      imageAsset: 'assets/images/home_owner_estimate_slide_b.png',
    ),
    _GalleryItemData(
      id: 'arched-1',
      title: 'Arched Gate Concept 1',
      height: 185,
      tag: 'Arched',
      imageAsset: 'assets/images/home_owner_estimate_slide_c.png',
    ),
    _GalleryItemData(
      id: 'modern-2',
      title: 'Modern Railing Concept 2',
      height: 185,
      tag: 'Modern',
      imageAsset: 'assets/images/home_owner_estimate_slide_a.png',
    ),
    _GalleryItemData(
      id: 'traditional-2',
      title: 'Traditional Gate Concept 2',
      height: 317,
      tag: 'Traditional',
      imageAsset: 'assets/images/home_owner_estimate_slide_b.png',
    ),
    _GalleryItemData(
      id: 'sliding-2',
      title: 'Sliding Gate Concept 2',
      height: 252,
      tag: 'Sliding',
      imageAsset: 'assets/images/home_owner_estimate_slide_c.png',
    ),
    _GalleryItemData(
      id: 'french-2',
      title: 'French Pattern Concept 2',
      height: 252,
      tag: 'French',
      imageAsset: 'assets/images/home_owner_estimate_slide_a.png',
    ),
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final args = RouteArgs.fromContext(context);
    final windowEstimates = args['windowEstimates'];
    final safetyGrillsStyle = args['safetyGrillsStyle'];
    final mainGateStyle = args['mainGateStyle'];
    final selectedStyle = args['selectedStyle'];
    final flowKind = RouteArgs.string(args, 'flowKind');
    final flowLabel = RouteArgs.string(args, 'flowLabel');
    final isSafetyGrillsFlow =
        flowKind == 'safetyGrills' ||
        (flowKind == null && safetyGrillsStyle != null);
    final isMainGateFlow =
        flowKind == 'mainGate' || (flowKind == null && mainGateStyle != null);
    final hideProductActions =
        flowKind == 'entranceDoor' ||
        flowKind == 'roomDoor' ||
        flowKind == 'kitchenWardrobe' ||
        flowKind == 'clothingWardrobe' ||
        flowKind == 'spaceDesigner';
    final materialType = RouteArgs.string(args, 'materialType') ?? 'UPVC';
    final query = _searchController.text.trim().toLowerCase();
    final filteredItems = _items.where((item) {
      final matchesFilter = _activeFilter == 'All' || item.tag == _activeFilter;
      final matchesSearch =
          query.isEmpty || item.tag.toLowerCase().contains(query);
      return matchesFilter && matchesSearch;
    }).toList();

    final leftColumn = <_GalleryItemData>[];
    final rightColumn = <_GalleryItemData>[];
    for (int i = 0; i < filteredItems.length; i++) {
      if (i.isEven) {
        leftColumn.add(filteredItems[i]);
      } else {
        rightColumn.add(filteredItems[i]);
      }
    }

    return ResponsivePage(
      designWidth: HomeOwnerInspirationGalleryPage._designWidth,
      designHeight: HomeOwnerInspirationGalleryPage._designHeight,
      backgroundColor: const Color(0xFFF0F5F3),
      statusBarForegroundColor: Colors.black,
      builder: (context, data) {
        final bottomNavHeight = data.sy(64).clamp(58.0, 68.0);
        final responsiveNavSpacer = data.height * 0.28;
        return Stack(
          fit: StackFit.expand,
          children: [
            SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                0,
                data.sy(59),
                0,
                bottomNavHeight + data.sy(20) + responsiveNavSpacer,
              ),
              child: Column(
                children: [
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: data.sx(16)),
                    child: _buildHeader(context, data),
                  ),
                  SizedBox(height: data.sy(12)),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: data.sx(8)),
                    child: _buildSearchBar(data),
                  ),
                  SizedBox(height: data.sy(10)),
                  SizedBox(
                    height: data.sy(38).clamp(34.0, 42.0),
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      physics: const ClampingScrollPhysics(),
                      padding: EdgeInsets.symmetric(horizontal: data.sx(8)),
                      itemCount: _filters.length,
                      separatorBuilder: (_, __) => SizedBox(width: data.sx(8)),
                      itemBuilder: (context, index) {
                        final filter = _filters[index];
                        final selected = filter == _activeFilter;
                        return InkWell(
                          onTap: () => setState(() => _activeFilter = filter),
                          borderRadius: BorderRadius.circular(data.sr(20)),
                          child: Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: data.sx(16),
                            ),
                            decoration: BoxDecoration(
                              gradient: selected
                                  ? AppColors.primaryGrGradient
                                  : null,
                              color: selected ? null : Colors.white,
                              borderRadius: BorderRadius.circular(data.sr(20)),
                              border: Border.all(
                                color: selected
                                    ? Colors.transparent
                                    : const Color(0xFFE5E5E5),
                              ),
                            ),
                            child: Center(
                              child: Text(
                                filter,
                                style: TextStyle(
                                  color: selected
                                      ? Colors.white
                                      : const Color(0xFF646464),
                                  fontWeight: FontWeight.w500,
                                  fontSize: data.sp(13).clamp(11.0, 13.0),
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  SizedBox(height: data.sy(10)),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: data.sx(8)),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: _GalleryColumn(
                            data: data,
                            items: leftColumn,
                            onTapItem: (item) =>
                                Navigator.of(context).pushNamed(
                                  AppRouter.homeOwnerInspirationProductDetails,
                                  arguments: {
                                    'designId': item.id,
                                    'title': item.title,
                                    'previewImageAsset': item.imageAsset,
                                    'windowEstimates': windowEstimates,
                                    'materialType': materialType,
                                    'isSafetyGrillsFlow': isSafetyGrillsFlow,
                                    'isMainGateFlow': isMainGateFlow,
                                    'safetyGrillsStyle': safetyGrillsStyle,
                                    'mainGateStyle': mainGateStyle,
                                    'selectedStyle': selectedStyle,
                                    'flowKind': flowKind,
                                    'flowLabel': flowLabel,
                                    'hideProductActions': hideProductActions,
                                  },
                                ),
                            onToggleLike: (item) {
                              setState(() {
                                DesignWishlist.instance.toggle(
                                  designId: item.id,
                                  title: item.title,
                                );
                              });
                            },
                          ),
                        ),
                        SizedBox(width: data.sx(12)),
                        Expanded(
                          child: _GalleryColumn(
                            data: data,
                            items: rightColumn,
                            onTapItem: (item) =>
                                Navigator.of(context).pushNamed(
                                  AppRouter.homeOwnerInspirationProductDetails,
                                  arguments: {
                                    'designId': item.id,
                                    'title': item.title,
                                    'previewImageAsset': item.imageAsset,
                                    'windowEstimates': windowEstimates,
                                    'materialType': materialType,
                                    'isSafetyGrillsFlow': isSafetyGrillsFlow,
                                    'isMainGateFlow': isMainGateFlow,
                                    'safetyGrillsStyle': safetyGrillsStyle,
                                    'mainGateStyle': mainGateStyle,
                                    'selectedStyle': selectedStyle,
                                    'flowKind': flowKind,
                                    'flowLabel': flowLabel,
                                    'hideProductActions': hideProductActions,
                                  },
                                ),
                            onToggleLike: (item) {
                              setState(() {
                                DesignWishlist.instance.toggle(
                                  designId: item.id,
                                  title: item.title,
                                );
                              });
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Responsive transparent spacer keeps bottom nav pinned
                  // on short-content filters and larger screens.
                  SizedBox(height: responsiveNavSpacer),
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
                includeBottomInset: false,
                disableActiveState: true,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildHeader(BuildContext context, ResponsivePageData data) {
    return SizedBox(
      height: data.sy(30).clamp(28.0, 34.0),
      child: Row(
        children: [
          InkWell(
            onTap: () {
              if (Navigator.of(context).canPop()) {
                Navigator.of(context).pop();
                return;
              }
              Navigator.of(
                context,
              ).pushReplacementNamed(AppRouter.homeOwnerSpaceDesigner);
            },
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
          SizedBox(width: data.sx(12)),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(
                'Inspiration Gallery',
                textAlign: TextAlign.right,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: data.sp(28).clamp(22.0, 28.0),
                  height: 24 / 28,
                  color: const Color(0xFF0A0A0A),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar(ResponsivePageData data) {
    return Container(
      height: data.sy(49).clamp(46.0, 52.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(data.sr(41)),
        border: Border.all(color: const Color(0xFFD7D7D7)),
      ),
      padding: EdgeInsets.symmetric(horizontal: data.sx(14)),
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
              decoration: InputDecoration(
                hintText: 'Search Designs...',
                hintStyle: TextStyle(
                  color: const Color(0xFF9CA3AF),
                  fontSize: data.sp(14).clamp(12.0, 14.0),
                  fontWeight: FontWeight.w400,
                ),
                border: InputBorder.none,
                isDense: true,
              ),
              style: TextStyle(
                color: const Color(0xFF3E3E3E),
                fontSize: data.sp(14).clamp(12.0, 14.0),
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
          Icon(
            Icons.tune_rounded,
            color: const Color(0xFF8C95A3),
            size: data.sr(18),
          ),
        ],
      ),
    );
  }
}

class _GalleryColumn extends StatelessWidget {
  const _GalleryColumn({
    required this.data,
    required this.items,
    required this.onTapItem,
    required this.onToggleLike,
  });

  final ResponsivePageData data;
  final List<_GalleryItemData> items;
  final ValueChanged<_GalleryItemData> onTapItem;
  final ValueChanged<_GalleryItemData> onToggleLike;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      separatorBuilder: (_, __) => SizedBox(height: data.sy(12)),
      itemBuilder: (context, index) {
        final item = items[index];
        return _GalleryCard(
          data: data,
          item: item,
          isLiked: DesignWishlist.instance.isSaved(item.id),
          onTap: () => onTapItem(item),
          onToggleLike: () => onToggleLike(item),
        );
      },
    );
  }
}

class _GalleryCard extends StatelessWidget {
  const _GalleryCard({
    required this.data,
    required this.item,
    required this.isLiked,
    required this.onTap,
    required this.onToggleLike,
  });

  final ResponsivePageData data;
  final _GalleryItemData item;
  final bool isLiked;
  final VoidCallback onTap;
  final VoidCallback onToggleLike;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(data.sr(12)),
      child: Container(
        height: data.sy(item.height.toDouble()).clamp(116.0, 317.0),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(data.sr(12)),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(item.imageAsset, fit: BoxFit.cover),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x0022141E), Color(0x6B22141E)],
                  stops: [0.7, 1.0],
                ),
              ),
            ),
            Positioned(
              top: data.sy(6),
              right: data.sx(6),
              child: InkWell(
                onTap: onToggleLike,
                child: Icon(
                  isLiked ? Icons.favorite : Icons.favorite_border_rounded,
                  color: isLiked ? const Color(0xFFE74C5B) : Colors.white,
                  size: data.sr(24).clamp(20.0, 24.0),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GalleryItemData {
  const _GalleryItemData({
    required this.id,
    required this.title,
    required this.height,
    required this.tag,
    required this.imageAsset,
  });

  final String id;
  final String title;
  final int height;
  final String tag;
  final String imageAsset;
}
