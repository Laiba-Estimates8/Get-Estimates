import 'package:app/app/router/app_router.dart';
import 'package:app/core/fabricator/design_wishlist.dart';
import 'package:app/core/navigation/route_args.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/presentation/widgets/fabricator_bottom_nav.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class FabricatorInspirationGalleryPage extends StatefulWidget {
  const FabricatorInspirationGalleryPage({super.key});

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  @override
  State<FabricatorInspirationGalleryPage> createState() =>
      _FabricatorInspirationGalleryPageState();
}

class _FabricatorInspirationGalleryPageState
    extends State<FabricatorInspirationGalleryPage> {
  final TextEditingController _searchController = TextEditingController();
  String _activeFilter = 'All';
  bool _loading = true;
  String _error = '';
  List<String> _filters = const ['All'];
  List<_GalleryItemData> _items = const [];

  static const _fallbackImageAsset =
      'assets/images/fabricator_estimate_slide_a.png';

  @override
  void initState() {
    super.initState();
    _loadGalleryItems();
  }

  List<String> _readStringList(dynamic value) {
    if (value is! List) {
      return const <String>[];
    }
    return value
        .map((item) => item.toString().trim())
        .where((item) => item.isNotEmpty)
        .toList();
  }

  String _extractPrimaryTag(Map<String, dynamic> data) {
    final tags = _readStringList(data['tags']);
    if (tags.isNotEmpty) {
      return tags.first;
    }
    final singleTag = (data['tag'] ?? '').toString().trim();
    if (singleTag.isNotEmpty) {
      return singleTag;
    }
    final category = (data['category'] ?? '').toString().trim();
    if (category.isNotEmpty) {
      return category;
    }
    return 'General';
  }

  int _computeCardHeight(String seed) {
    const heights = [116, 185, 203, 252, 317];
    final index =
        seed.codeUnits.fold<int>(0, (total, unit) => total + unit) %
        heights.length;
    return heights[index];
  }

  Future<void> _loadGalleryItems() async {
    try {
      setState(() {
        _loading = true;
        _error = '';
      });

      final snapshot = await FirebaseFirestore.instance
          .collection('inspiration_gallery')
          .where('status', isEqualTo: 'active')
          .orderBy('updatedAt', descending: true)
          .limit(200)
          .get();

      final mapped = snapshot.docs
          .map((doc) {
            final data = doc.data();
            final targetApps = _readStringList(data['targetApps']);
            final visibleToFabricator =
                targetApps.isEmpty || targetApps.contains('fabricator');
            if (!visibleToFabricator) {
              return null;
            }

            final title = (data['title'] ?? '').toString().trim();
            final imageUrl = (data['imageUrl'] ?? '').toString().trim();
            return _GalleryItemData(
              id: doc.id,
              title: title.isEmpty ? 'Design ${doc.id.substring(0, 6)}' : title,
              height: _computeCardHeight(doc.id),
              tag: _extractPrimaryTag(data),
              imageAsset: _fallbackImageAsset,
              imageUrl: imageUrl,
            );
          })
          .whereType<_GalleryItemData>()
          .toList();

      final availableTags =
          mapped
              .map((item) => item.tag.trim())
              .where((tag) => tag.isNotEmpty)
              .toSet()
              .toList()
            ..sort();

      if (!mounted) return;
      setState(() {
        _items = mapped;
        _filters = ['All', ...availableTags];
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Failed to load inspiration gallery.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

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
          query.isEmpty ||
          item.tag.toLowerCase().contains(query) ||
          item.title.toLowerCase().contains(query);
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
      designWidth: FabricatorInspirationGalleryPage._designWidth,
      designHeight: FabricatorInspirationGalleryPage._designHeight,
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
                  if (_loading)
                    Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: data.sx(12),
                        vertical: data.sy(6),
                      ),
                      child: const Align(
                        alignment: Alignment.centerLeft,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                  if (_error.isNotEmpty)
                    Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: data.sx(12),
                        vertical: data.sy(4),
                      ),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          _error,
                          style: TextStyle(
                            color: const Color(0xFFB91C1C),
                            fontSize: data.sp(12).clamp(10.0, 12.0),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  SizedBox(
                    height: data.sy(38).clamp(34.0, 42.0),
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      physics: const ClampingScrollPhysics(),
                      padding: EdgeInsets.symmetric(horizontal: data.sx(8)),
                      itemCount: _filters.length,
                      separatorBuilder: (context, index) =>
                          SizedBox(width: data.sx(8)),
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
                                  AppRouter.fabricatorInspirationProductDetails,
                                  arguments: {
                                    'designId': item.id,
                                    'title': item.title,
                                    'previewImageAsset': item.imageAsset,
                                    'previewImageUrl': item.imageUrl,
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
                                  AppRouter.fabricatorInspirationProductDetails,
                                  arguments: {
                                    'designId': item.id,
                                    'title': item.title,
                                    'previewImageAsset': item.imageAsset,
                                    'previewImageUrl': item.imageUrl,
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
              child: FabricatorBottomNav(
                data: data,
                activeTab: FabricatorNavTab.home,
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
              ).pushReplacementNamed(AppRouter.fabricatorSpaceDesigner);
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
      separatorBuilder: (context, index) => SizedBox(height: data.sy(12)),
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
            if (item.imageUrl != null && item.imageUrl!.isNotEmpty)
              Positioned.fill(
                child: Image.network(
                  item.imageUrl!,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) =>
                      Image.asset(item.imageAsset, fit: BoxFit.cover),
                ),
              ),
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
    this.imageUrl,
  });

  final String id;
  final String title;
  final int height;
  final String tag;
  final String imageAsset;
  final String? imageUrl;
}
