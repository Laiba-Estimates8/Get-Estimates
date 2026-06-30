import 'package:app/core/home_owner/home_owner_saved_tab.dart';
import 'package:flutter/material.dart';

/// Implemented by [HomeOwnerMainShellState] so tab pages can switch tabs without
/// importing the shell widget (avoids circular imports).
abstract class HomeOwnerDashboardShellHost {
  void selectHomeOwnerMainTab(int index);
  void showHomeOwnerSavedTab(HomeOwnerSavedTab tab);
}

/// Locates [HomeOwnerDashboardShellHost] above [context], if any.
HomeOwnerDashboardShellHost? tryReadHomeOwnerDashboardShellHost(
  BuildContext context,
) {
  HomeOwnerDashboardShellHost? found;
  context.visitAncestorElements((element) {
    if (element is StatefulElement) {
      switch (element.state) {
        case final HomeOwnerDashboardShellHost host:
          found = host;
          return false;
        default:
          break;
      }
    }
    return true;
  });
  return found;
}
