import 'package:flutter_test/flutter_test.dart';
import 'package:office_suite/constants/module_nav.dart';

void main() {
  test('CTO can open Architect subscriptions', () {
    final routes = modulesForRole('cto').map((item) => item.route);

    expect(routes, contains(routeArchitectSubscriptions));
  });

  test('Super Admin can open Architect subscriptions', () {
    final routes = modulesForRole('superadmin').map((item) => item.route);

    expect(routes, contains(routeArchitectSubscriptions));
  });

  test('ordinary office roles cannot open Architect subscriptions', () {
    final routes = modulesForRole('hr').map((item) => item.route);

    expect(routes, isNot(contains(routeArchitectSubscriptions)));
  });

  test('secondary CTO role adds Architect subscriptions once', () {
    final routes = modulesForRoles(const ['hr', 'cto'])
        .map((item) => item.route)
        .where((route) => route == routeArchitectSubscriptions);

    expect(routes, hasLength(1));
  });
}
