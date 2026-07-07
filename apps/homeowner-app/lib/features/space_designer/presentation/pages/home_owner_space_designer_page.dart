import 'dart:async' show unawaited;
import 'dart:convert';
import 'dart:typed_data';

import 'package:app/app/router/app_router.dart';
import 'package:app/core/images/firestore_image_precache.dart';
import 'package:app/core/space_designer/space_designer_room_icons_base64.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/estimates/shared/data/services/home_owner_category_backend_service.dart';
import 'package:app/features/space_designer/application/usecases/load_space_rooms_usecase.dart';
import 'package:app/features/space_designer/data/repositories/space_designer_repository_impl.dart';
import 'package:app/features/space_designer/domain/entities/space_room.dart';
import 'package:app/shared/widgets/firestore_image.dart';
import 'package:app/features/shell/presentation/widgets/home_owner_bottom_nav.dart';
import 'package:app/shared/widgets/home_owner_mint_sheet_layout.dart';
import 'package:app/shared/presentation/responsive_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class HomeOwnerSpaceDesignerPage extends StatefulWidget {
  const HomeOwnerSpaceDesignerPage({super.key});

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  @override
  State<HomeOwnerSpaceDesignerPage> createState() =>
      _HomeOwnerSpaceDesignerPageState();
}

class _HomeOwnerSpaceDesignerPageState
    extends State<HomeOwnerSpaceDesignerPage> {
  int _selectedIndex = -1;
  List<_RoomItem> _rooms = List<_RoomItem>.from(_defaultRoomItems);
  bool _loadingRooms = true;

  static const List<_RoomItem> _defaultRoomItems = [
    _RoomItem(
      id: 'kitchen',
      label: 'Kitchen',
      icon: Icons.tune_rounded,
      iconColor: Color(0xFFF97316),
      iconBg: Color(0x00FFFFFF),
      iconSvgBase64: SpaceDesignerRoomIconsBase64.kitchen,
    ),
    _RoomItem(
      id: 'living_room',
      label: 'Living Room',
      icon: Icons.chair_alt_outlined,
      iconColor: Color(0xFF3A7057),
      iconBg: Color(0x00FFFFFF),
      iconSvgBase64: SpaceDesignerRoomIconsBase64.livingRoom,
    ),
    _RoomItem(
      id: 'bedroom',
      label: 'Bedroom',
      icon: Icons.bedroom_parent_outlined,
      iconColor: Color(0xFF8B5CF6),
      iconBg: Color(0x00FFFFFF),
      iconSvgBase64: SpaceDesignerRoomIconsBase64.bedroom,
    ),
    _RoomItem(
      id: 'home_office',
      label: 'Home Office',
      icon: Icons.desktop_windows_outlined,
      iconColor: Color(0xFF10B981),
      iconBg: Color(0x00FFFFFF),
      iconSvgBase64: SpaceDesignerRoomIconsBase64.homeOffice,
    ),
    _RoomItem(
      id: 'bathroom',
      label: 'Bathroom',
      icon: Icons.bathtub_outlined,
      iconColor: Color(0xFF06B6D4),
      iconBg: Color(0x00FFFFFF),
      iconSvgBase64: SpaceDesignerRoomIconsBase64.bathroom,
    ),
    _RoomItem(
      id: 'dining_room',
      label: 'Dining Room',
      icon: Icons.menu_book_outlined,
      iconColor: Color(0xFFF43F5E),
      iconBg: Color(0x00FFFFFF),
      iconSvgBase64: SpaceDesignerRoomIconsBase64.diningRoom,
    ),
    _RoomItem(
      id: 'study_room',
      label: 'Study Room',
      icon: Icons.auto_stories_outlined,
      iconColor: Color(0xFF4F46E5),
      iconBg: Color(0x00FFFFFF),
      iconSvgBase64: SpaceDesignerRoomIconsBase64.studyRoom,
    ),
    _RoomItem(
      id: 'restaurant',
      label: 'Restaurant',
      icon: Icons.dinner_dining_outlined,
      iconColor: Color(0xFFEAB308),
      iconBg: Color(0x00FFFFFF),
      iconSvgBase64: SpaceDesignerRoomIconsBase64.restaurant,
    ),
    _RoomItem(
      id: 'gaming_room',
      label: 'Gaming Room',
      icon: Icons.sports_esports_outlined,
      iconColor: Color(0xFF8B5CF6),
      iconBg: Color(0x00FFFFFF),
      iconSvgBase64: SpaceDesignerRoomIconsBase64.gamingRoom,
    ),
    _RoomItem(
      id: 'office',
      label: 'Office',
      icon: Icons.business_center_outlined,
      iconColor: Color(0xFF2563EB),
      iconBg: Color(0x00FFFFFF),
      iconSvgBase64: SpaceDesignerRoomIconsBase64.office,
    ),
    _RoomItem(
      id: 'attic',
      label: 'Attic',
      icon: Icons.cottage_outlined,
      iconColor: Color(0xFF78716C),
      iconBg: Color(0x00FFFFFF),
      iconSvgBase64: SpaceDesignerRoomIconsBase64.attic,
    ),
    _RoomItem(
      id: 'toilet',
      label: 'Toilet',
      icon: Icons.wc_outlined,
      iconColor: Color(0xFF14B8A6),
      iconBg: Color(0x00FFFFFF),
      iconSvgBase64: SpaceDesignerRoomIconsBase64.toilet,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _loadRoomsFromFirestore();
  }

  Future<void> _loadRoomsFromFirestore() async {
    try {
      final rooms = await LoadSpaceRoomsUseCase(
        SpaceDesignerRepositoryImpl(HomeOwnerCategoryBackendService()),
      )();
      final merged = rooms.map(_roomItemFromEntity).toList(growable: false);
      if (!mounted) return;
      setState(() {
        _rooms = merged;
        _loadingRooms = false;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        unawaited(
          FirestoreImagePrecache.warmUris(
            context,
            merged.map((r) => r.imageUrl ?? ''),
            limit: 16,
            logicalTileSize: 120,
          ),
        );
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _rooms = List<_RoomItem>.from(_defaultRoomItems);
        _loadingRooms = false;
      });
    }
  }

  _RoomItem _roomItemFromEntity(SpaceRoom room) {
    return _RoomItem(
      id: room.id,
      label: room.label,
      icon: _iconForKey(room.iconKey),
      iconColor: Color(room.iconColorValue),
      iconBg: Color(room.iconBackgroundValue),
      imageUrl: room.imageUrl,
      iconSvgBase64: room.iconSvgBase64,
    );
  }

  IconData _iconForKey(String iconKey) {
    switch (iconKey) {
      case 'tune_rounded':
        return Icons.tune_rounded;
      case 'chair_alt_outlined':
        return Icons.chair_alt_outlined;
      case 'bedroom_parent_outlined':
        return Icons.bedroom_parent_outlined;
      case 'desktop_windows_outlined':
        return Icons.desktop_windows_outlined;
      case 'bathtub_outlined':
        return Icons.bathtub_outlined;
      case 'menu_book_outlined':
        return Icons.menu_book_outlined;
      case 'auto_stories_outlined':
        return Icons.auto_stories_outlined;
      case 'dinner_dining_outlined':
        return Icons.dinner_dining_outlined;
      case 'sports_esports_outlined':
        return Icons.sports_esports_outlined;
      case 'business_center_outlined':
        return Icons.business_center_outlined;
      case 'cottage_outlined':
        return Icons.cottage_outlined;
      case 'wc_outlined':
        return Icons.wc_outlined;
      case 'label_outline_rounded':
      default:
        return Icons.label_outline_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final routeBackdrop = HomeOwnerMintSheetColors.mintBackgroundOf(context);
    return ResponsivePage(
      designWidth: HomeOwnerSpaceDesignerPage._designWidth,
      designHeight: HomeOwnerSpaceDesignerPage._designHeight,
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
              title: 'Space Designer',
              onBack: () {
                if (Navigator.of(context).canPop()) {
                  Navigator.of(context).pop();
                  return;
                }
                Navigator.of(
                  context,
                ).pushReplacementNamed(AppRouter.homeOwnerLetsCalculate);
              },
            ),
            sheetChild: _loadingRooms
                ? const Center(child: CircularProgressIndicator(strokeWidth: 2))
                : ListView.separated(
                    padding: HomeOwnerStackedNavLayout.scrollBottomOnly(
                      context,
                      data,
                    ),
                    itemCount: _rooms.length,
                    separatorBuilder: (_, _) => SizedBox(height: data.sy(10)),
                    itemBuilder: (context, index) {
                      final item = _rooms[index];
                      final selected = index == _selectedIndex;
                      return _RoomCard(
                        data: data,
                        item: item,
                        selected: selected,
                        onTap: () {
                          setState(() => _selectedIndex = index);
                          Navigator.of(context).pushNamed(
                            AppRouter.homeOwnerInspirationGallery,
                            arguments: {
                              'flowKind': 'spaceDesigner',
                              'flowLabel': item.label,
                              'spaceRoomId': item.id,
                            },
                          );
                        },
                      );
                    },
                  ),
          ),
          bottom: HomeOwnerBottomNav(
            data: data,
            activeTab: HomeOwnerNavTab.home,
            disableActiveState: true,
            useViewPaddingBottomInset: true,
            onTabSelected: (i) =>
                HomeOwnerBottomNav.navigateToDashboardTab(context, i),
          ),
        );
      },
    );
  }
}

class _RoomCard extends StatelessWidget {
  const _RoomCard({
    required this.data,
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final ResponsivePageData data;
  final _RoomItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final url = item.imageUrl;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(data.sr(8)),
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.symmetric(
          horizontal: data.sx(18),
          vertical: data.sy(18),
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
            color: HomeOwnerMintSheetColors.innerCardBorderOf(context),
            width: 1,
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
            Container(
              width: data.sr(48).clamp(44.0, 48.0),
              height: data.sr(48).clamp(44.0, 48.0),
              decoration: BoxDecoration(
                color: item.iconBg,
                shape: BoxShape.circle,
              ),
              clipBehavior: Clip.antiAlias,
              child: url != null && url.isNotEmpty
                  ? FirestoreImage(
                      uri: url,
                      fit: BoxFit.cover,
                      placeholder: Icon(
                        item.icon,
                        color: item.iconColor,
                        size: data.sr(24).clamp(20.0, 24.0),
                      ),
                    )
                  : _buildRoomIconGlyph(data, item),
            ),
            SizedBox(width: data.sx(16)),
            Expanded(
              child: Text(
                item.label,
                style: TextStyle(
                  fontSize: data.sp(16).clamp(14.0, 16.0),
                  fontWeight: FontWeight.w600,
                  color: selected
                      ? Colors.white
                      : (isDark ? AppColors.darkText : AppColors.text),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Firestore image URL wins; else minified SVG (base64); else Material icon.
  static Widget _buildRoomIconGlyph(ResponsivePageData data, _RoomItem item) {
    final b64 = item.iconSvgBase64;
    if (b64 != null && b64.isNotEmpty) {
      final side = data.sr(48).clamp(44.0, 48.0);
      try {
        final bytes = Uint8List.fromList(base64Decode(b64));
        return SvgPicture.memory(
          bytes,
          width: side,
          height: side,
          fit: BoxFit.contain,
          allowDrawingOutsideViewBox: true,
        );
      } catch (_) {
        return Icon(
          item.icon,
          color: item.iconColor,
          size: data.sr(24).clamp(20.0, 24.0),
        );
      }
    }
    return Icon(
      item.icon,
      color: item.iconColor,
      size: data.sr(24).clamp(20.0, 24.0),
    );
  }
}

class _RoomItem {
  const _RoomItem({
    required this.id,
    required this.label,
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    this.imageUrl,
    this.iconSvgBase64,
  });

  final String id;
  final String label;
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String? imageUrl;

  /// Minified UTF-8 SVG stored as base64 (see [SpaceDesignerRoomIconsBase64]).
  final String? iconSvgBase64;
}
