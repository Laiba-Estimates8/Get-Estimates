import 'package:app/app/router/homeowner_shell_route_names.dart';

enum HomeOwnerNavTab { home, saved, projects, profile }

extension HomeOwnerNavTabX on HomeOwnerNavTab {
  int get index => HomeOwnerNavTab.values.indexOf(this);

  bool get requiresAuthentication => this == HomeOwnerNavTab.projects;

  String get routeName {
    return switch (this) {
      HomeOwnerNavTab.home => HomeownerShellRouteNames.home,
      HomeOwnerNavTab.saved => HomeownerShellRouteNames.saved,
      HomeOwnerNavTab.projects => HomeownerShellRouteNames.projects,
      HomeOwnerNavTab.profile => HomeownerShellRouteNames.profile,
    };
  }

  static HomeOwnerNavTab fromIndex(int index) {
    return switch (index.clamp(0, HomeOwnerNavTab.values.length - 1)) {
      0 => HomeOwnerNavTab.home,
      1 => HomeOwnerNavTab.saved,
      2 => HomeOwnerNavTab.projects,
      _ => HomeOwnerNavTab.profile,
    };
  }
}
