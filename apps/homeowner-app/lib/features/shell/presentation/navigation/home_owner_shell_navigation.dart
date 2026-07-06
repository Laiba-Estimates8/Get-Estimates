import 'package:app/app/router/homeowner_shell_route_names.dart';
import 'package:app/features/auth/application/models/homeowner_auth_access.dart';
import 'package:app/features/auth/presentation/navigation/homeowner_auth_gate.dart';
import 'package:app/features/estimates/shared/data/stores/saved_estimates_store.dart';
import 'package:app/features/projects/data/stores/saved_projects_store.dart';
import 'package:app/features/shell/presentation/navigation/home_owner_nav_tab.dart';
import 'package:flutter/material.dart';

class HomeOwnerShellNavigation {
  const HomeOwnerShellNavigation._();

  static Future<void> navigateToDashboardTab(
    BuildContext context,
    HomeOwnerNavTab tab,
  ) async {
    final navigator = Navigator.of(context);

    if (tab.requiresAuthentication && !HomeownerAuthGate.isAuthenticated) {
      await HomeownerAuthGate.requireAuth(
        context,
        intent: HomeownerAuthIntent(
          routeName: tab.routeName,
          fallbackRouteName: HomeownerShellRouteNames.home,
        ),
        message: authMessageForTab(tab),
      );
      return;
    }

    switch (tab) {
      case HomeOwnerNavTab.home:
        navigator.pushReplacementNamed(HomeownerShellRouteNames.home);
      case HomeOwnerNavTab.saved:
        SavedEstimatesStore.instance.clearGlow();
        navigator.pushReplacementNamed(HomeownerShellRouteNames.saved);
      case HomeOwnerNavTab.projects:
        SavedProjectsStore.instance.clearGlow();
        navigator.pushReplacementNamed(HomeownerShellRouteNames.projects);
      case HomeOwnerNavTab.profile:
        navigator.pushReplacementNamed(
          HomeownerShellRouteNames.profile,
          arguments: {
            HomeownerShellRouteNames.profilePopRouteKey:
                profileReturnRouteForContext(context),
          },
        );
    }
  }

  static String authMessageForTab(HomeOwnerNavTab tab) {
    return switch (tab) {
      HomeOwnerNavTab.home =>
        'Browse as a guest, then enter your phone number with OTP when you want to open homeowner tools.',
      HomeOwnerNavTab.saved =>
        'Enter your phone number to open your saved estimates and synced items.',
      HomeOwnerNavTab.projects =>
        'Enter your phone number to manage projects and marketplace activity.',
      HomeOwnerNavTab.profile =>
        'Enter your phone number to open profile, settings, and account tools.',
    };
  }

  static String profileReturnRouteForContext(BuildContext context) {
    final previousRoute = ModalRoute.of(context)?.settings.name;
    if (previousRoute != null &&
        previousRoute.isNotEmpty &&
        previousRoute != HomeownerShellRouteNames.profile) {
      return previousRoute;
    }
    return HomeownerShellRouteNames.home;
  }
}
