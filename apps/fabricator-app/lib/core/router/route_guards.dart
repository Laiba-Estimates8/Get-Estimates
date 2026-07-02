import 'package:go_router/go_router.dart';

class AppRouteGuards {
  const AppRouteGuards._();

  static String? redirect(
    GoRouterState state, {
    required bool isReady,
  }) {
    if (!isReady) {
      return null;
    }
    return null;
  }
}
