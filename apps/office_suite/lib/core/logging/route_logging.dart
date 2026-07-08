import 'package:logger/logger.dart';
import 'package:office_suite/core/logging/office_suite_logger.dart';

class OfficeSuiteRouteLogger {
  const OfficeSuiteRouteLogger._();

  static bool requestModuleChange({
    required String fromRoute,
    required String toRoute,
    required String role,
    required void Function(String route) onSelect,
    String? uid,
  }) {
    final normalizedFromRoute = fromRoute.trim().isEmpty
        ? OfficeSuiteLogger.homeRoute
        : fromRoute.trim();
    final normalizedToRoute = toRoute.trim().isEmpty
        ? OfficeSuiteLogger.homeRoute
        : toRoute.trim();

    if (normalizedFromRoute == normalizedToRoute) {
      return false;
    }

    if (normalizedToRoute != OfficeSuiteLogger.homeRoute) {
      openModule(
        fromRoute: normalizedFromRoute,
        toRoute: normalizedToRoute,
        role: role,
        uid: uid,
      );
    }

    onSelect(normalizedToRoute);
    return true;
  }

  static void openModule({
    required String fromRoute,
    required String toRoute,
    required String role,
    String? uid,
  }) {
    OfficeSuiteLogger.routeEvent(
      'route_navigate_start',
      fromRoute: fromRoute,
      toRoute: toRoute,
      role: role,
      uid: uid,
    );
  }

  static void completeModule({
    required String fromRoute,
    required String toRoute,
    required String role,
    String? uid,
  }) {
    OfficeSuiteLogger.routeEvent(
      'route_navigate_complete',
      fromRoute: fromRoute,
      toRoute: toRoute,
      role: role,
      uid: uid,
    );
  }

  static void pop({
    required String fromRoute,
    required String toRoute,
    required String role,
    String? uid,
  }) {
    OfficeSuiteLogger.routeEvent(
      'route_pop',
      fromRoute: fromRoute,
      toRoute: toRoute,
      role: role,
      uid: uid,
    );
  }

  static void blocked({
    required String fromRoute,
    required String toRoute,
    required String reason,
    required String role,
    String? uid,
  }) {
    OfficeSuiteLogger.routeEvent(
      'route_blocked',
      fromRoute: fromRoute,
      toRoute: toRoute,
      role: role,
      uid: uid,
      reason: reason,
      level: Level.warning,
    );
  }
}
