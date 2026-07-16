import 'package:app/shared/models/homeowner_auth_access.dart';
import 'package:app/features/auth/presentation/navigation/homeowner_auth_gate.dart';
import 'package:app/features/estimates/shared/data/stores/saved_estimates_store.dart';
import 'package:app/core/logging/homeowner_logger.dart';
import 'package:app/core/navigation/route_to_frame_instrumentation.dart';
import 'package:app/features/estimates/saved_estimates/presentation/pages/homeowner_estimates_page.dart';
import 'package:app/features/projects/data/stores/saved_projects_store.dart';
import 'package:app/features/projects/presentation/pages/homeowner_projects_page.dart';
import 'package:app/features/profile/presentation/pages/homeowner_profile_settings_page.dart';
import 'package:app/features/shell/presentation/navigation/home_owner_nav_tab.dart';
import 'package:app/app/router/home_owner_saved_tab.dart';
import 'package:app/features/shell/presentation/navigation/home_tab_reselect_scroll.dart';
import 'package:app/features/shell/presentation/navigation/home_owner_shell_navigation.dart';
import 'package:app/features/shell/presentation/widgets/home_owner_bottom_nav.dart';
import 'package:app/features/shell/presentation/widgets/home_owner_dashboard_shell_host.dart';
import 'package:app/features/shell/presentation/pages/home_owner_home_page.dart';
import 'package:app/features/shell/presentation/widgets/home_owner_floating_cart_button.dart';
import 'package:app/shared/presentation/responsive_page.dart';
import 'package:flutter/material.dart';

class HomeOwnerMainShell extends StatefulWidget {
  const HomeOwnerMainShell({
    super.key,
    this.initialTabIndex = 0,
    this.highlightEstimateId,
    this.initialSavedTab = HomeOwnerSavedTab.estimates,
  });

  final int initialTabIndex;
  final String? highlightEstimateId;
  final HomeOwnerSavedTab initialSavedTab;

  @override
  State<HomeOwnerMainShell> createState() => HomeOwnerMainShellState();
}

class HomeOwnerMainShellState extends State<HomeOwnerMainShell>
    implements HomeOwnerDashboardShellHost {
  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  static const _tab0Key = PageStorageKey('homeowner_shell_tab0');
  static const _tab1Key = PageStorageKey('homeowner_shell_tab1');
  static const _tab2Key = PageStorageKey('homeowner_shell_tab2');
  static const _tab3Key = PageStorageKey('homeowner_shell_tab3');

  late HomeOwnerNavTab _selectedTab;
  late HomeOwnerSavedTab _savedPrimaryTab;

  @override
  void initState() {
    super.initState();
    _selectedTab = HomeOwnerNavTabX.fromIndex(widget.initialTabIndex);
    _savedPrimaryTab = widget.initialSavedTab;
    logFirstFrameAfterPaint(runtimeType);
  }

  void selectTab(int index) {
    final nextTab = HomeOwnerNavTabX.fromIndex(index);
    if (_selectedTab == nextTab) return;
    HomeownerLogger.uiAction('shell_tab_select_programmatic', <String, Object?>{
      'feature': 'shell',
      'route': nextTab.routeName,
      'traceId': HomeownerLogger.activeTraceId,
      'fromTab': _selectedTab.name,
      'toTab': nextTab.name,
    });
    setState(() => _selectedTab = nextTab);
  }

  @override
  void selectHomeOwnerMainTab(int index) {
    final requestedTab = HomeOwnerNavTabX.fromIndex(index);
    if (requestedTab == HomeOwnerNavTab.home &&
        _selectedTab == HomeOwnerNavTab.home) {
      HomeownerLogger.uiAction('shell_home_reselect', <String, Object?>{
        'feature': 'shell',
        'route': requestedTab.routeName,
        'traceId': HomeownerLogger.activeTraceId,
        'tab': requestedTab.name,
      });
      HomeTabReselectScroll.scrollHomeToTop();
      return;
    }
    selectTab(requestedTab.index);
  }

  @override
  void showHomeOwnerSavedTab(HomeOwnerSavedTab tab) {
    HomeownerLogger.uiAction('shell_saved_tab_open', <String, Object?>{
      'feature': 'shell',
      'route': HomeOwnerNavTab.saved.routeName,
      'traceId': HomeownerLogger.activeTraceId,
      'savedTab': tab.name,
    });
    setState(() {
      _savedPrimaryTab = tab;
      _selectedTab = HomeOwnerNavTab.saved;
    });
  }

  Future<void> _onTabSelected(int index) async {
    final nextTab = HomeOwnerNavTabX.fromIndex(index);
    if (nextTab == HomeOwnerNavTab.home &&
        _selectedTab == HomeOwnerNavTab.home) {
      HomeownerLogger.uiAction('shell_home_reselect', <String, Object?>{
        'feature': 'shell',
        'route': nextTab.routeName,
        'traceId': HomeownerLogger.activeTraceId,
        'tab': nextTab.name,
      });
      HomeTabReselectScroll.scrollHomeToTop();
      return;
    }
    HomeownerLogger.uiAction('shell_bottom_nav_tap', <String, Object?>{
      'feature': 'shell',
      'route': nextTab.routeName,
      'traceId': HomeownerLogger.activeTraceId,
      'fromTab': _selectedTab.name,
      'toTab': nextTab.name,
    });
    if (nextTab.requiresAuthentication && !HomeownerAuthGate.isAuthenticated) {
      HomeownerLogger.uiAction('shell_auth_prompt_open', <String, Object?>{
        'feature': 'shell',
        'route': nextTab.routeName,
        'traceId': HomeownerLogger.activeTraceId,
        'requestedTab': nextTab.name,
      });
      await HomeownerAuthGate.requireAuth(
        context,
        intent: HomeownerAuthIntent(
          routeName: nextTab.routeName,
          fallbackRouteName: HomeOwnerNavTab.home.routeName,
        ),
        message: HomeOwnerShellNavigation.authMessageForTab(nextTab),
      );
      return;
    }
    if (nextTab == HomeOwnerNavTab.saved) {
      SavedEstimatesStore.instance.clearGlow();
    } else if (nextTab == HomeOwnerNavTab.projects) {
      SavedProjectsStore.instance.clearGlow();
    }
    setState(() => _selectedTab = nextTab);
  }

  Widget _buildTabStack() {
    return IndexedStack(
      index: _selectedTab.index,
      sizing: StackFit.expand,
      children: [
        TickerMode(
          enabled: _selectedTab == HomeOwnerNavTab.home,
          child: const HomeOwnerInterfacePage(key: _tab0Key),
        ),
        TickerMode(
          enabled: _selectedTab == HomeOwnerNavTab.saved,
          child: HomeOwnerEstimatesPage(
            key: _tab1Key,
            highlightEstimateId: widget.highlightEstimateId,
            initialPrimaryTab: _savedPrimaryTab,
          ),
        ),
        TickerMode(
          enabled: _selectedTab == HomeOwnerNavTab.projects,
          child: const HomeownerProjectsPage(key: _tab2Key),
        ),
        TickerMode(
          enabled: _selectedTab == HomeOwnerNavTab.profile,
          child: const HomeownerProfilePage(key: _tab3Key),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBody: true,
      resizeToAvoidBottomInset: false,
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
              Positioned.fill(child: _buildTabStack()),
              Positioned(
                right: data.sx(20).clamp(16.0, 28.0),
                bottom:
                    data.homeOwnerShellNavOverlayHeight(context) + data.sy(14),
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
                    activeTab: _selectedTab,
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
