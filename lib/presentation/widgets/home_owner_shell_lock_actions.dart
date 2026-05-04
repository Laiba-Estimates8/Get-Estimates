import 'package:flutter/material.dart';

/// Exposes shell-level lock actions to descendants (e.g. Profile) without
/// importing [HomeOwnerMainShell] (avoids circular imports).
class HomeOwnerShellLockActions extends InheritedWidget {
  const HomeOwnerShellLockActions({
    super.key,
    required this.onQuickSignInDisabled,
    required super.child,
  });

  /// Clear biometric gate after user disables Quick Sign-In in Profile.
  final VoidCallback onQuickSignInDisabled;

  @override
  bool updateShouldNotify(HomeOwnerShellLockActions oldWidget) {
    return onQuickSignInDisabled != oldWidget.onQuickSignInDisabled;
  }

  static HomeOwnerShellLockActions? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<HomeOwnerShellLockActions>();
  }
}
