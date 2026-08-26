import 'package:app/core/router/route_guards.dart';
import 'package:app/core/router/app_router.dart';
import 'package:app/core/router/route_names.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('gallery and public profile routes are public', () {
    expect(
      AppRouteGuards.isPublic(RouteNames.fabricatorInspirationGallery),
      isTrue,
    );
    expect(AppRouteGuards.isPublic('/public/fabricator/metal-works'), isTrue);
  });

  test('approved workflow routes are not public', () {
    expect(AppRouteGuards.isPublic(RouteNames.fabricatorProjectBids), isFalse);
    expect(AppRouteGuards.isPublic(RouteNames.fabricatorProjects), isFalse);
    expect(AppRouteGuards.isPublic(RouteNames.architectProjects), isFalse);
    expect(AppRouteGuards.isPublic(RouteNames.architectProfile), isFalse);
  });

  test('architect dashboard preview remains public', () {
    expect(AppRouteGuards.isPublic(RouteNames.architectWorkspace), isTrue);
    expect(AppRouteGuards.isPublic(RouteNames.architectDashboard), isTrue);
  });

  test('returning architect login opens sign in instead of sign up', () {
    expect(AppRouter.architectSignIn, RouteNames.loginSignupSixSignIn);
    expect(AppRouter.architectSignIn, isNot(RouteNames.loginSignupOne));
  });

  test('unfinished estimate routes remain disabled', () {
    expect(
      AppRouteGuards.disabledRoutes,
      contains(RouteNames.fabricatorLetsCalculate),
    );
  });
}
