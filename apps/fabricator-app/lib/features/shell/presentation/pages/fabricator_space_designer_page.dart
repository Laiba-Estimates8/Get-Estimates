import 'package:go_router/go_router.dart';
import 'package:app/core/router/app_router.dart';
import 'package:app/core/router/route_payloads.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/shared/widgets/responsive_page.dart';
import 'package:flutter/material.dart';

class FabricatorSpaceDesignerPage extends StatefulWidget {
  const FabricatorSpaceDesignerPage({super.key});

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  @override
  State<FabricatorSpaceDesignerPage> createState() =>
      _FabricatorSpaceDesignerPageState();
}

class _FabricatorSpaceDesignerPageState
    extends State<FabricatorSpaceDesignerPage> {
  int _selectedIndex = -1;

  static const _rooms = [
    _RoomItem(
      label: 'Kitchen',
      icon: Icons.tune_rounded,
      iconColor: Color(0xFFF97316),
      iconBg: Color(0xFFFFF7ED),
    ),
    _RoomItem(
      label: 'Living Room',
      icon: Icons.chair_alt_outlined,
      iconColor: Color(0xFF3A7057),
      iconBg: Color(0xFFF0F5F3),
    ),
    _RoomItem(
      label: 'Bedroom',
      icon: Icons.bedroom_parent_outlined,
      iconColor: Color(0xFF8B5CF6),
      iconBg: Color(0xFFFAF5FF),
    ),
    _RoomItem(
      label: 'Home Office',
      icon: Icons.desktop_windows_outlined,
      iconColor: Color(0xFF10B981),
      iconBg: Color(0xFFECFDF5),
    ),
    _RoomItem(
      label: 'Bathroom',
      icon: Icons.bathtub_outlined,
      iconColor: Color(0xFF06B6D4),
      iconBg: Color(0xFFECFEFF),
    ),
    _RoomItem(
      label: 'Dining Room',
      icon: Icons.menu_book_outlined,
      iconColor: Color(0xFFF43F5E),
      iconBg: Color(0xFFFFF1F2),
    ),
    _RoomItem(
      label: 'Study Room',
      icon: Icons.auto_stories_outlined,
      iconColor: Color(0xFF4F46E5),
      iconBg: Color(0xFFEEF2FF),
    ),
    _RoomItem(
      label: 'Restaurant',
      icon: Icons.dinner_dining_outlined,
      iconColor: Color(0xFFEAB308),
      iconBg: Color(0xFFFEFCE8),
    ),
    _RoomItem(
      label: 'Gaming Room',
      icon: Icons.sports_esports_outlined,
      iconColor: Color(0xFF8B5CF6),
      iconBg: Color(0xFFF5F3FF),
    ),
    _RoomItem(
      label: 'Office',
      icon: Icons.business_center_outlined,
      iconColor: Color(0xFF2563EB),
      iconBg: Color(0xFFEFF6FF),
    ),
    _RoomItem(
      label: 'Attic',
      icon: Icons.cottage_outlined,
      iconColor: Color(0xFF78716C),
      iconBg: Color(0xFFF5F5F4),
    ),
    _RoomItem(
      label: 'Toilet',
      icon: Icons.wc_outlined,
      iconColor: Color(0xFF14B8A6),
      iconBg: Color(0xFFF0FDFA),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return ResponsivePage(
      designWidth: FabricatorSpaceDesignerPage._designWidth,
      designHeight: FabricatorSpaceDesignerPage._designHeight,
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
                'Space Designer',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: data.sp(40).clamp(26.0, 40.0),
                  color: Colors.black,
                ),
              ),
              SizedBox(height: data.sy(4)),
              Text(
                'Lets give a soul to your dream',
                style: TextStyle(
                  fontWeight: FontWeight.w500,
                  fontSize: data.sp(16).clamp(13.0, 16.0),
                  color: const Color(0xFF646464),
                ),
              ),
              SizedBox(height: data.sy(16)),
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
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
                      context.pushNamed(
                        AppRouter.fabricatorInspirationGallery,
                        extra: InspirationGalleryRoutePayload(
                          flowKind: 'spaceDesigner',
                          flowLabel: item.label,
                        ),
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
            context.goNamed(AppRouter.fabricatorLetsCalculate);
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
              child: Icon(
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

class _RoomItem {
  const _RoomItem({
    required this.label,
    required this.icon,
    required this.iconColor,
    required this.iconBg,
  });

  final String label;
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
}
