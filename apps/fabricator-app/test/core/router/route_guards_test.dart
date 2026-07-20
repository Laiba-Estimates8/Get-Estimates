import 'package:app/core/router/route_guards.dart';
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
  });

  test('unfinished estimate routes remain disabled', () {
    expect(
      AppRouteGuards.disabledRoutes,
      contains(RouteNames.fabricatorLetsCalculate),
    );
  });
}
