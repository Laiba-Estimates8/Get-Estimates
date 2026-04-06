import 'package:app/app/router/app_router.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/data/services/home_owner_category_backend_service.dart';
import 'package:app/presentation/widgets/firestore_image.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:flutter/material.dart';

/// Ceilings → room type → Inspiration Gallery (products).
class HomeOwnerCeilingsPage extends StatefulWidget {
  const HomeOwnerCeilingsPage({super.key});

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
      iconBg: Color(0xFFFFF7ED),
    ),
    _CeilingRoomItem(
      id: 'living_room',
      label: 'Living Room',
      icon: Icons.chair_alt_outlined,
      iconColor: Color(0xFF3A7057),
      iconBg: Color(0xFFF0F5F3),
    ),
    _CeilingRoomItem(
      id: 'bedroom',
      label: 'Bedroom',
      icon: Icons.bedroom_parent_outlined,
      iconColor: Color(0xFF8B5CF6),
      iconBg: Color(0xFFFAF5FF),
    ),
    _CeilingRoomItem(
      id: 'home_office',
      label: 'Home Office',
      icon: Icons.desktop_windows_outlined,
      iconColor: Color(0xFF10B981),
      iconBg: Color(0xFFECFDF5),
    ),
    _CeilingRoomItem(
      id: 'bathroom',
      label: 'Bathroom',
      icon: Icons.bathtub_outlined,
      iconColor: Color(0xFF06B6D4),
      iconBg: Color(0xFFECFEFF),
    ),
    _CeilingRoomItem(
      id: 'dining_room',
      label: 'Dining Room',
      icon: Icons.menu_book_outlined,
      iconColor: Color(0xFFF43F5E),
      iconBg: Color(0xFFFFF1F2),
    ),
    _CeilingRoomItem(
      id: 'study_room',
      label: 'Study Room',
      icon: Icons.auto_stories_outlined,
      iconColor: Color(0xFF4F46E5),
      iconBg: Color(0xFFEEF2FF),
    ),
    _CeilingRoomItem(
      id: 'restaurant',
      label: 'Restaurant',
      icon: Icons.dinner_dining_outlined,
      iconColor: Color(0xFFEAB308),
      iconBg: Color(0xFFFEFCE8),
    ),
    _CeilingRoomItem(
      id: 'gaming_room',
      label: 'Gaming Room',
      icon: Icons.sports_esports_outlined,
      iconColor: Color(0xFF8B5CF6),
      iconBg: Color(0xFFF5F3FF),
    ),
    _CeilingRoomItem(
      id: 'office',
      label: 'Office',
      icon: Icons.business_center_outlined,
      iconColor: Color(0xFF2563EB),
      iconBg: Color(0xFFEFF6FF),
    ),
    _CeilingRoomItem(
      id: 'attic',
      label: 'Attic',
      icon: Icons.cottage_outlined,
      iconColor: Color(0xFF78716C),
      iconBg: Color(0xFFF5F5F4),
    ),
    _CeilingRoomItem(
      id: 'toilet',
      label: 'Toilet',
      icon: Icons.wc_outlined,
      iconColor: Color(0xFF14B8A6),
      iconBg: Color(0xFFF0FDFA),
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

  static List<_CeilingRoomItem> _mergeCeilingRooms(Map<String, dynamic> config) {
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
      final imageUrl = fromDb != null
          ? (resolveFirestoreImageUri(fromDb)?.trim() ?? '')
          : '';
      final iconColor = _parseHexColor(fromDb?['iconColor'] as String?);
      final baseColor = iconColor ?? def.iconColor;
      merged.add(
        _CeilingRoomItem(
          id: def.id,
          label: (label != null && label.isNotEmpty) ? label : def.label,
          icon: def.icon,
          iconColor: baseColor,
          iconBg: Color.lerp(baseColor, Colors.white, 0.88) ?? def.iconBg,
          imageUrl: imageUrl.isNotEmpty ? imageUrl : null,
        ),
      );
    }

    for (final entry in byId.entries) {
      final id = entry.key;
      if (id == 'ceilings' || defaultIds.contains(id)) continue;
      final m = entry.value;
      final label = (m['label'] as String?)?.trim();
      final imageUrl = resolveFirestoreImageUri(m)?.trim() ?? '';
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
        ),
      );
    }

    return merged;
  }

  @override
  Widget build(BuildContext context) {
    return ResponsivePage(
      designWidth: HomeOwnerCeilingsPage._designWidth,
      designHeight: HomeOwnerCeilingsPage._designHeight,
      backgroundColor: const Color(0xFFF0F5F3),
      statusBarForegroundColor: Colors.black,
      builder: (context, data) {
        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            data.sx(16),
            data.sy(48),
            data.sx(16),
            data.sy(20),
          ),
          child: Column(
            children: [
              _buildTopRow(context, data),
              SizedBox(height: data.sy(16)),
              Text(
                'Ceilings',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: data.sp(40).clamp(26.0, 40.0),
                  color: Colors.black,
                ),
              ),
              SizedBox(height: data.sy(4)),
              Text(
                'Choose a room to browse ceiling designs',
                style: TextStyle(
                  fontWeight: FontWeight.w500,
                  fontSize: data.sp(16).clamp(13.0, 16.0),
                  color: const Color(0xFF646464),
                ),
              ),
              SizedBox(height: data.sy(16)),
              if (_loadingRooms)
                Padding(
                  padding: EdgeInsets.symmetric(vertical: data.sy(24)),
                  child: const Center(
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
              else
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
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
                        Navigator.of(context).pushNamed(
                          AppRouter.homeOwnerInspirationGallery,
                          arguments: {
                            'flowKind': 'ceilings',
                            'flowLabel': item.label,
                            'ceilingRoomId': item.id,
                          },
                        );
                      },
                    );
                  },
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTopRow(BuildContext context, ResponsivePageData data) {
    return Row(
      children: [
        InkWell(
          onTap: () {
            if (Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
              return;
            }
            Navigator.of(context).pushReplacementNamed(
              AppRouter.homeOwnerInterface,
            );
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
        const Spacer(),
        Icon(
          Icons.help_outline_rounded,
          size: data.sr(18).clamp(16.0, 18.0),
          color: const Color(0xFF334155),
        ),
      ],
    );
  }
}

class _CeilingRoomCard extends StatelessWidget {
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
  Widget build(BuildContext context) {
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
          color: selected ? null : Colors.white,
          gradient: selected ? AppColors.primaryGrGradient : null,
          borderRadius: BorderRadius.circular(data.sr(8)),
          border: Border.all(color: const Color(0xFFF1F5F9), width: 2),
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
                  : Icon(
                      item.icon,
                      color: item.iconColor,
                      size: data.sr(24).clamp(20.0, 24.0),
                    ),
            ),
            SizedBox(width: data.sx(16)),
            Expanded(
              child: Text(
                item.label,
                style: TextStyle(
                  fontSize: data.sp(16).clamp(14.0, 16.0),
                  fontWeight: FontWeight.w600,
                  color: selected ? Colors.white : const Color(0xFF334155),
                ),
              ),
            ),
          ],
        ),
      ),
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
  });

  final String id;
  final String label;
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String? imageUrl;
}
