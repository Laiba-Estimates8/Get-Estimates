import 'package:app/core/navigation/route_to_frame_instrumentation.dart';
import 'package:app/core/home_owner/home_tab_reselect_scroll.dart';
import 'package:app/core/home_owner/saved_estimates_store.dart';
import 'package:app/core/home_owner/saved_projects_store.dart';
import 'package:app/presentation/pages/roles/home_owner_estimates_page.dart';
import 'package:app/presentation/pages/roles/home_owner_interface_page.dart';
import 'package:app/presentation/pages/roles/home_owner_profile_page.dart';
import 'package:app/presentation/pages/roles/home_owner_projects_page.dart';
import 'package:app/presentation/widgets/home_owner_biometric_app_lock.dart';
import 'package:app/presentation/widgets/home_owner_bottom_nav.dart';
import 'package:app/presentation/widgets/home_owner_floating_cart_button.dart';
import 'package:app/presentation/widgets/home_owner_shell_lock_actions.dart';
import 'package:app/presentation/widgets/home_owner_dashboard_shell_host.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:flutter/material.dart';

/// Single persistent shell for the four homeowner dashboard tabs.
///
/// Sub-flows should use [Navigator.pushNamed] on top of this route so the
/// entire shell (including bottom nav) is covered.
///
/// Tab switching is **instant** (single child from [build] — no [AnimatedSwitcher]
/// or route); [Navigator] pushes use the app’s instant (zero-duration) transition.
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

  /// [PageStorage] buckets so scroll state can survive tab switches when the
  /// child subtree is torn down and rebuilt.
  static const _tab0Key = PageStorageKey('homeowner_shell_tab0');
  static const _tab1Key = PageStorageKey('homeowner_shell_tab1');
  static const _tab2Key = PageStorageKey('homeowner_shell_tab2');
  static const _tab3Key = PageStorageKey('homeowner_shell_tab3');

  late int _selectedIndex;

  final GlobalKey<HomeOwnerBiometricAppLockState> _biometricAppLockKey =
      GlobalKey<HomeOwnerBiometricAppLockState>();

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.initialTabIndex.clamp(0, 3);
    logFirstFrameAfterPaint(runtimeType);
  }

  /// Switch the visible main tab. Only the active tab is mounted, so the
  /// others dispose (stopping their streams) until the user returns; scroll
  /// position is best-effort restored via [PageStorageKey].
  void selectTab(int index) {
    final next = index.clamp(0, 3);
    if (_selectedIndex == next) return;
    setState(() => _selectedIndex = next);
  }

  @override
  void selectHomeOwnerMainTab(int index) {
    if (index == 0 && _selectedIndex == 0) {
      HomeTabReselectScroll.scrollHomeToTop();
      return;
    }
    selectTab(index);
  }

  HomeOwnerNavTab get _activeTab => HomeOwnerNavTab.values[_selectedIndex];

  void _onTabSelected(int index) {
    if (index == 0 && _selectedIndex == 0) {
      HomeTabReselectScroll.scrollHomeToTop();
      return;
    }
    if (index == 1) {
      SavedEstimatesStore.instance.clearGlow();
    } else if (index == 2) {
      SavedProjectsStore.instance.clearGlow();
    }
    selectTab(index);
  }

  Widget _buildActiveTab() {
    switch (_selectedIndex) {
      case 0:
        return const HomeOwnerInterfacePage(key: _tab0Key);
      case 1:
        return HomeOwnerEstimatesPage(
          key: _tab1Key,
          highlightEstimateId: widget.highlightEstimateId,
        );
      case 2:
        return const HomeOwnerProjectsPage(key: _tab2Key);
      case 3:
        return const HomeOwnerProfilePage(key: _tab3Key);
      default:
        return const SizedBox.shrink();
    }
  }

  @override
  Widget build(BuildContext context) {
    return HomeOwnerShellLockActions(
      onQuickSignInDisabled: () => _biometricAppLockKey.currentState
          ?.onQuickSignInDisabledFromSettings(),
      child: Scaffold(
        // Let each tab (e.g. home hero) own the first pixel; avoids a second scaffold
        // tint at the very top over the inner [ResponsivePage].
        backgroundColor: Colors.transparent,
        // Align with [ResponsivePage] so the tab’s body (and any bottom padding)
        // can paint behind [HomeOwnerBottomNav] the same as stacked shell routes.
        extendBody: true,
        resizeToAvoidBottomInset: true,
        body: LayoutBuilder(
          builder: (context, constraints) {
            final data = ResponsivePageData.fromConstraints(
              context,
              constraints,
              designWidth: _designWidth,
              designHeight: _designHeight,
            );
            return HomeOwnerBiometricAppLock(
              key: _biometricAppLockKey,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(child: _buildActiveTab()),
                  Positioned(
                    right: data.sx(20).clamp(16.0, 28.0),
                    bottom: data.homeOwnerShellNavOverlayHeight(context) +
                        data.sy(14),
                    child: HomeOwnerFloatingCartButton(data: data),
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
              ),
            );
          },
        ),
      ),
    );
  }
}
