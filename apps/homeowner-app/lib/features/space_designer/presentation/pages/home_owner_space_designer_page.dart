import 'dart:async' show unawaited;
import 'dart:convert';
import 'dart:typed_data';

import 'package:app/app/router/app_router.dart';
import 'package:app/core/space_designer/space_designer_room_icons_base64.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/space_designer/domain/entities/space_room.dart';
import 'package:app/features/space_designer/data/support/space_designer_presentation_support.dart';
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
      final rooms = await loadSpaceDesignerRooms();
      final merged = rooms.map(_roomItemFromEntity).toList(growable: false);
      if (!mounted) return;
      setState(() {
        _rooms = merged;
        _loadingRooms = false;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        unawaited(warmSpaceDesignerRoomImages(context, rooms));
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
                AppRouter.go(context, AppRouter.homeOwnerLetsCalculate);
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
                          AppRouter.push(
                            context,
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

class _RoomCard extends StatefulWidget {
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
  State<_RoomCard> createState() => _RoomCardState();
}

class _RoomCardState extends State<_RoomCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final item = widget.item;
    final selected = widget.selected;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final localAsset = _localRoomAsset(item.id);
    return AnimatedScale(
      scale: _pressed ? 0.975 : 1,
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOutCubic,
      child: InkWell(
        onTap: widget.onTap,
        onHighlightChanged: (value) => setState(() => _pressed = value),
        borderRadius: BorderRadius.circular(data.sr(12)),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          width: double.infinity,
          padding: EdgeInsets.symmetric(
            horizontal: data.sx(16),
            vertical: data.sy(13),
          ),
          decoration: BoxDecoration(
            color: selected
                ? null
                : (isDark
                      ? AppColors.darkSurface
                      : HomeOwnerMintSheetColors.sheetCard),
            gradient: selected ? AppColors.primaryGrGradient : null,
            borderRadius: BorderRadius.circular(data.sr(12)),
            border: Border.all(
              color: HomeOwnerMintSheetColors.innerCardBorderOf(context),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: selected
                    ? AppColors.primaryGrEnd.withValues(alpha: 0.22)
                    : const Color(0x12000000),
                blurRadius: selected ? 16 : 8,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Row(
            children: [
              SizedBox(
                width: data.sr(72).clamp(64.0, 74.0),
                height: data.sr(72).clamp(64.0, 74.0),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: data.sr(62),
                      height: data.sr(62),
                      decoration: BoxDecoration(
                        gradient: selected
                            ? LinearGradient(
                                colors: [
                                  Colors.white.withValues(alpha: 0.24),
                                  Colors.white.withValues(alpha: 0.08),
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              )
                            : LinearGradient(
                                colors: [
                                  item.iconColor.withValues(alpha: 0.30),
                                  const Color(
                                    0xFFF97316,
                                  ).withValues(alpha: 0.20),
                                  const Color(
                                    0xFF8B5CF6,
                                  ).withValues(alpha: 0.20),
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: item.iconColor.withValues(alpha: 0.16),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                    ),
                    _localRoomIcon(data, item, localAsset),
                  ],
                ),
              ),
              SizedBox(width: data.sx(14)),
              Expanded(
                child: Text(
                  item.label,
                  style: TextStyle(
                    fontSize: data.sp(16).clamp(14.0, 16.0),
                    fontWeight: FontWeight.w700,
                    color: selected
                        ? Colors.white
                        : (isDark ? AppColors.darkText : AppColors.text),
                  ),
                ),
              ),
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                width: data.sr(32),
                height: data.sr(32),
                decoration: BoxDecoration(
                  color: selected
                      ? Colors.white.withValues(alpha: 0.18)
                      : AppColors.primaryGrStart.withValues(alpha: 0.09),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.arrow_forward_rounded,
                  size: data.sr(17),
                  color: selected ? Colors.white : AppColors.primaryGrEnd,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static Widget _localRoomIcon(
    ResponsivePageData data,
    _RoomItem item,
    String asset,
  ) {
    return Image.asset(
      asset,
      width: data.sr(72).clamp(64.0, 74.0),
      height: data.sr(72).clamp(64.0, 74.0),
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
      errorBuilder: (_, _, _) => _buildRoomIconGlyph(data, item),
    );
  }

  static String _localRoomAsset(String id) {
    const assets = <String, String>{
      'kitchen': 'assets/images/space_room_kitchen_colorful_3d.png',
      'living_room': 'assets/images/space_room_living_room_colorful_3d.png',
      'bedroom': 'assets/images/space_room_bedroom_colorful_3d.png',
      'home_office': 'assets/images/space_room_home_office_colorful_3d.png',
      'bathroom': 'assets/images/space_room_bathroom_colorful_3d.png',
      'dining_room': 'assets/images/space_room_dining_room_colorful_3d.png',
      'study_room': 'assets/images/space_room_study_room_colorful_3d.png',
      'restaurant': 'assets/images/space_room_restaurant_colorful_3d.png',
      'gaming_room': 'assets/images/space_room_gaming_room_colorful_3d.png',
      'office': 'assets/images/space_room_office_colorful_3d.png',
      'attic': 'assets/images/space_room_attic_colorful_3d.png',
      'toilet': 'assets/images/space_room_toilet_colorful_3d.png',
    };
    return assets[id] ?? 'assets/images/space_room_living_room_colorful_3d.png';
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
