import 'package:app/core/home_owner/saved_estimates_store.dart';
import 'package:app/core/home_owner/saved_projects_store.dart';
import 'package:app/presentation/pages/roles/home_owner_estimates_page.dart';
import 'package:app/presentation/pages/roles/home_owner_interface_page.dart';
import 'package:app/presentation/pages/roles/home_owner_profile_page.dart';
import 'package:app/presentation/pages/roles/home_owner_projects_page.dart';
import 'package:app/presentation/widgets/home_owner_bottom_nav.dart';
import 'package:app/presentation/widgets/home_owner_dashboard_shell_host.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:flutter/material.dart';

/// Single persistent shell for the four homeowner dashboard tabs.
///
/// Sub-flows should use [Navigator.pushNamed] on top of this route so the
/// entire shell (including bottom nav) is covered.
class HomeOwnerMainShell extends StatefulWidget {
  const HomeOwnerMainShell({
    super.key,
    this.initialTabIndex = 0,
    this.highlightEstimateId,
  });

  /// 0 = Home, 1 = Estimates, 2 = Projects, 3 = Profile
  final int initialTabIndex;

  /// When opening the Estimates tab from a notification, scroll/pulse this row
  /// (Firestore `saved_estimates` doc id or `designId` / `{uid}_{designId}`).
  final String? highlightEstimateId;

  @override
  State<HomeOwnerMainShell> createState() => HomeOwnerMainShellState();
}

class HomeOwnerMainShellState extends State<HomeOwnerMainShell>
    implements HomeOwnerDashboardShellHost {
  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  late int _selectedIndex;

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.initialTabIndex.clamp(0, 3);
  }

  /// Switch the visible main tab (no route replacement — preserves tab state).
  void selectTab(int index) {
    final next = index.clamp(0, 3);
    if (_selectedIndex == next) return;
    setState(() => _selectedIndex = next);
  }

  @override
  void selectHomeOwnerMainTab(int index) {
    selectTab(index);
  }

  HomeOwnerNavTab get _activeTab => HomeOwnerNavTab.values[_selectedIndex];

  void _onTabSelected(int index) {
    if (index == 1) {
      SavedEstimatesStore.instance.clearGlow();
    } else if (index == 2) {
      SavedProjectsStore.instance.clearGlow();
    }
    selectTab(index);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final data = ResponsivePageData.fromConstraints(
            context,
            constraints,
            designWidth: _designWidth,
            designHeight: _designHeight,
          );
          return Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: IndexedStack(
                  index: _selectedIndex,
                  sizing: StackFit.expand,
                  clipBehavior: Clip.none,
                  children: [
                    const HomeOwnerInterfacePage(),
                    HomeOwnerEstimatesPage(
                      highlightEstimateId: widget.highlightEstimateId,
                    ),
                    const HomeOwnerProjectsPage(),
                    const HomeOwnerProfilePage(),
                  ],
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Material(
                  type: MaterialType.transparency,
                  child: HomeOwnerBottomNav(
                    data: data,
                    activeTab: _activeTab,
                    onTabSelected: _onTabSelected,
                    useViewPaddingBottomInset: true,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
