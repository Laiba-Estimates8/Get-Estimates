import 'package:flutter/material.dart';

/// Global navigator key for push from services (FCM / local notifications)
/// where no [BuildContext] is available.
class AppNavigator {
  AppNavigator._();

  static final GlobalKey<NavigatorState> key = GlobalKey<NavigatorState>();
}
