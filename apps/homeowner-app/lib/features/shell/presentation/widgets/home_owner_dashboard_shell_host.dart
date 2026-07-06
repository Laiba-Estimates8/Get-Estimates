import 'package:app/features/shell/presentation/navigation/home_owner_saved_tab.dart';
import 'package:flutter/material.dart';

abstract class HomeOwnerDashboardShellHost {
  void selectHomeOwnerMainTab(int index);
  void showHomeOwnerSavedTab(HomeOwnerSavedTab tab);
}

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
