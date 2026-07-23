import 'dart:async' show unawaited;
import 'dart:convert';
import 'dart:typed_data';

import 'package:app/app/router/app_router.dart';
import 'package:app/core/space_designer/space_designer_room_icons_base64.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/estimates/shared/data/services/home_owner_category_backend_service.dart';
import 'package:app/features/estimates/shared/data/services/estimate_image_warmup_service.dart';
import 'package:app/shared/widgets/firestore_image.dart';
import 'package:app/features/shell/presentation/widgets/home_owner_bottom_nav.dart';
import 'package:app/shared/widgets/home_owner_mint_sheet_layout.dart';
import 'package:app/shared/presentation/responsive_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Ceilings → room type → Inspiration Gallery → product → dimensions → estimate.
class HomeOwnerCeilingsPage extends StatefulWidget {
  const HomeOwnerCeilingsPage({
    super.key,
    this.boardEstimateMode = false,
    this.boardEstimateId,
  });

  final bool boardEstimateMode;
  final String? boardEstimateId;

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  @override
  State<HomeOwnerCeilingsPage> createState() => _HomeOwnerCeilingsPageState();
}

class _HomeOwnerCeilingsPageState extends State<HomeOwnerCeilingsPage> {
  int _selectedIndex = -1;
  List<_CeilingRoomItem> _rooms = List<_CeilingRoomItem>.from(
    _defaultCeilingRoomItems,
  );
  bool _loadingRooms = true;

  static const List<_CeilingRoomItem> _defaultCeilingRoomItems = [
    _CeilingRoomItem(
      id: 'kitchen',
      label: 'Kitchen',
      icon: Icons.tune_rounded,
      iconColor: Color(0xFFF97316),
      iconBg: Color(0x00FFFFFF),
      iconSvgBase64: SpaceDesignerRoomIconsBase64.kitchen,
    ),
    _CeilingRoomItem(
      id: 'living_room',
      label: 'Living Room',
      icon: Icons.chair_alt_outlined,
      iconColor: Color(0xFF3A7057),
      iconBg: Color(0x00FFFFFF),
      iconSvgBase64: SpaceDesignerRoomIconsBase64.livingRoom,
    ),
    _CeilingRoomItem(
      id: 'bedroom',
      label: 'Bedroom',
      icon: Icons.bedroom_parent_outlined,
      iconColor: Color(0xFF8B5CF6),
      iconBg: Color(0x00FFFFFF),
      iconSvgBase64: SpaceDesignerRoomIconsBase64.bedroom,
    ),
    _CeilingRoomItem(
      id: 'home_office',
      label: 'Home Office',
      icon: Icons.desktop_windows_outlined,
      iconColor: Color(0xFF10B981),
      iconBg: Color(0x00FFFFFF),
      iconSvgBase64: SpaceDesignerRoomIconsBase64.homeOffice,
    ),
    _CeilingRoomItem(
      id: 'bathroom',
      label: 'Bathroom',
      icon: Icons.bathtub_outlined,
      iconColor: Color(0xFF06B6D4),
      iconBg: Color(0x00FFFFFF),
      iconSvgBase64: SpaceDesignerRoomIconsBase64.bathroom,
    ),
    _CeilingRoomItem(
      id: 'dining_room',
      label: 'Dining Room',
      icon: Icons.menu_book_outlined,
      iconColor: Color(0xFFF43F5E),
      iconBg: Color(0x00FFFFFF),
      iconSvgBase64: SpaceDesignerRoomIconsBase64.diningRoom,
    ),
    _CeilingRoomItem(
      id: 'study_room',
      label: 'Study Room',
      icon: Icons.auto_stories_outlined,
      iconColor: Color(0xFF4F46E5),
      iconBg: Color(0x00FFFFFF),
      iconSvgBase64: SpaceDesignerRoomIconsBase64.studyRoom,
    ),
    _CeilingRoomItem(
      id: 'restaurant',
      label: 'Restaurant',
      icon: Icons.dinner_dining_outlined,
      iconColor: Color(0xFFEAB308),
      iconBg: Color(0x00FFFFFF),
      iconSvgBase64: SpaceDesignerRoomIconsBase64.restaurant,
    ),
    _CeilingRoomItem(
      id: 'gaming_room',
      label: 'Gaming Room',
      icon: Icons.sports_esports_outlined,
      iconColor: Color(0xFF8B5CF6),
      iconBg: Color(0x00FFFFFF),
      iconSvgBase64: SpaceDesignerRoomIconsBase64.gamingRoom,
    ),
    _CeilingRoomItem(
      id: 'office',
      label: 'Office',
      icon: Icons.business_center_outlined,
      iconColor: Color(0xFF2563EB),
      iconBg: Color(0x00FFFFFF),
      iconSvgBase64: SpaceDesignerRoomIconsBase64.office,
    ),
    _CeilingRoomItem(
      id: 'attic',
      label: 'Attic',
      icon: Icons.cottage_outlined,
      iconColor: Color(0xFF78716C),
      iconBg: Color(0x00FFFFFF),
      iconSvgBase64: SpaceDesignerRoomIconsBase64.attic,
    ),
    _CeilingRoomItem(
      id: 'toilet',
      label: 'Toilet',
      icon: Icons.wc_outlined,
      iconColor: Color(0xFF14B8A6),
      iconBg: Color(0x00FFFFFF),
      iconSvgBase64: SpaceDesignerRoomIconsBase64.toilet,
    ),
  ];

  static final Map<String, _CeilingRoomItem> _defaultById = {
    for (final r in _defaultCeilingRoomItems) r.id: r,
  };

  @override
  void initState() {
    super.initState();
    _loadRoomsFromFirestore();
  }

  Future<void> _loadRoomsFromFirestore() async {
    try {
      final config = await HomeOwnerCategoryBackendService()
          .fetchCategoryConfig();
      final merged = _mergeCeilingRooms(config);
      if (!mounted) return;
      setState(() {
        _rooms = merged;
        _loadingRooms = false;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        unawaited(
          EstimateImageWarmupService.warmUris(
            context,
            merged.map((r) => r.imageUrl ?? ''),
            limit: 16,
            logicalTileSize: 120,
          ),
        );
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingRooms = false);
    }
  }

  static Color? _parseHexColor(String? raw) {
    if (raw == null) return null;
    var s = raw.trim();
    if (s.isEmpty) return null;
    if (s.startsWith('#')) s = s.substring(1);
    if (s.length == 6) {
      final v = int.tryParse(s, radix: 16);
      if (v == null) return null;
      return Color(0xFF000000 | v);
    }
    if (s.length == 8) {
      final v = int.tryParse(s, radix: 16);
      if (v == null) return null;
      return Color(v);
    }
    return null;
  }

  static List<_CeilingRoomItem> _mergeCeilingRooms(
    Map<String, dynamic> config,
  ) {
    final sub = config['subCategories'];
    if (sub is! Map) {
      return List<_CeilingRoomItem>.from(_defaultCeilingRoomItems);
    }
    final rawList = sub['ceilings'];
    if (rawList is! List) {
      return List<_CeilingRoomItem>.from(_defaultCeilingRoomItems);
    }

    final byId = <String, Map<String, dynamic>>{};
    for (final e in rawList) {
      if (e is Map<String, dynamic>) {
        final id = e['id']?.toString();
        if (id != null && id.isNotEmpty) {
          byId[id] = e;
        }
      } else if (e is Map) {
        final id = e['id']?.toString();
        if (id != null && id.isNotEmpty) {
          byId[id] = Map<String, dynamic>.from(e);
        }
      }
    }

    final defaultIds = _defaultById.keys.toSet();
    final merged = <_CeilingRoomItem>[];

    for (final def in _defaultCeilingRoomItems) {
      final fromDb = byId[def.id];
      final label = (fromDb?['label'] as String?)?.trim();
      final fromDbUris = fromDb != null
          ? collectFirestoreImageUris(fromDb)
          : const <String>[];
      final imageUrl = fromDbUris.isNotEmpty ? fromDbUris.first : '';
      final iconColor = _parseHexColor(fromDb?['iconColor'] as String?);
      final baseColor = iconColor ?? def.iconColor;
      merged.add(
        _CeilingRoomItem(
          id: def.id,
          label: (label != null && label.isNotEmpty) ? label : def.label,
          icon: def.icon,
          iconColor: baseColor,
          iconBg: def.iconSvgBase64 != null
              ? def.iconBg
              : (Color.lerp(baseColor, Colors.white, 0.88) ?? def.iconBg),
          imageUrl: imageUrl.isNotEmpty ? imageUrl : null,
          iconSvgBase64: def.iconSvgBase64,
        ),
      );
    }

    for (final entry in byId.entries) {
      final id = entry.key;
      if (id == 'ceilings' || defaultIds.contains(id)) continue;
      final m = entry.value;
      final label = (m['label'] as String?)?.trim();
      final roomUris = collectFirestoreImageUris(m);
      final imageUrl = roomUris.isNotEmpty ? roomUris.first : '';
      final iconColor =
          _parseHexColor(m['iconColor'] as String?) ?? const Color(0xFF3A7057);
      merged.add(
        _CeilingRoomItem(
          id: id,
          label: (label != null && label.isNotEmpty) ? label : id,
          icon: Icons.label_outline_rounded,
          iconColor: iconColor,
          iconBg:
              Color.lerp(iconColor, Colors.white, 0.88) ??
              const Color(0xFFF0F5F3),
          imageUrl: imageUrl.isNotEmpty ? imageUrl : null,
          iconSvgBase64: null,
        ),
      );
    }

    return merged;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final routeBackdrop = HomeOwnerMintSheetColors.mintBackgroundOf(context);
    return ResponsivePage(
      designWidth: HomeOwnerCeilingsPage._designWidth,
      designHeight: HomeOwnerCeilingsPage._designHeight,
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
              title: 'Ceilings',
              onBack: () {
                if (Navigator.of(context).canPop()) {
                  Navigator.of(context).pop();
                  return;
                }
                AppRouter.go(context, AppRouter.homeOwnerInterface);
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
                      return _CeilingRoomCard(
                        data: data,
                        item: item,
                        selected: selected,
                        onTap: () {
                          setState(() => _selectedIndex = index);
                          AppRouter.push(
                            context,
                            AppRouter.homeOwnerInspirationGallery,
                            arguments: {
                              'flowKind': 'ceilings',
                              'flowLabel': item.label,
                              'ceilingRoomId': item.id,
                              if (widget.boardEstimateMode)
                                'boardEstimateMode': true,
                              if (widget.boardEstimateId != null)
                                'boardEstimateId': widget.boardEstimateId,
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

class _CeilingRoomCard extends StatefulWidget {
  const _CeilingRoomCard({
    required this.data,
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final ResponsivePageData data;
  final _CeilingRoomItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_CeilingRoomCard> createState() => _CeilingRoomCardState();
}

class _CeilingRoomCardState extends State<_CeilingRoomCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final item = widget.item;
    final selected = widget.selected;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isTablet = data.width >= 700;
    return AnimatedScale(
      scale: _pressed ? 0.975 : 1,
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOutCubic,
      child: Align(
        alignment: Alignment.center,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: isTablet ? 560.0 : double.infinity,
          ),
          child: InkWell(
            onTap: widget.onTap,
            onHighlightChanged: (value) => setState(() => _pressed = value),
            borderRadius: BorderRadius.circular(data.sr(8)),
            child: Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(
                horizontal: isTablet
                    ? data.sx(14).clamp(14.0, 18.0)
                    : data.sx(18),
                vertical: isTablet
                    ? data.sy(14).clamp(12.0, 16.0)
                    : data.sy(18),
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
                        _localRoomIcon(data, item),
                      ],
                    ),
                  ),
                  SizedBox(
                    width: isTablet
                        ? data.sx(12).clamp(10.0, 14.0)
                        : data.sx(16),
                  ),
                  Expanded(
                    child: Text(
                      item.label,
                      style: TextStyle(
                        fontSize: isTablet
                            ? data.sp(15).clamp(13.0, 15.0)
                            : data.sp(16).clamp(14.0, 16.0),
                        fontWeight: FontWeight.w600,
                        color: selected
                            ? Colors.white
                            : (isDark ? AppColors.darkText : AppColors.text),
                      ),
                    ),
                  ),
                  Container(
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
        ),
      ),
    );
  }

  static Widget _localRoomIcon(ResponsivePageData data, _CeilingRoomItem item) {
    return Image.asset(
      _localRoomAsset(item.id),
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

  /// Same as Space Designer: Firestore image wins; else embedded SVG; else Material.
  static Widget _buildRoomIconGlyph(
    ResponsivePageData data,
    _CeilingRoomItem item,
  ) {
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

class _CeilingRoomItem {
  const _CeilingRoomItem({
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

  /// Same minified SVG base64 as [SpaceDesignerRoomIconsBase64].
  final String? iconSvgBase64;
}
