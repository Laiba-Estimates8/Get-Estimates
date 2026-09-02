import 'package:flutter_test/flutter_test.dart';
import 'package:office_suite/constants/module_nav.dart';

void main() {
  test('support leadership roles receive the separate WhatChimp module', () {
    for (final role in ['cto', 'superadmin', 'admin', 'operationsmanager']) {
      final routes = modulesForRole(role).map((item) => item.route);
      expect(routes, contains(routeWhatChimp), reason: role);
      expect(routes, contains(routeTickets), reason: role);
    }
  });

  test('CX receives both Customer Tickets and WhatChimp workspaces', () {
    final routes = modulesForRole('cx').map((item) => item.route);
    expect(routes, containsAll([routeTickets, routeWhatChimp]));
  });

  test('non-support department does not receive WhatChimp automatically', () {
    final routes = modulesForRole('hr').map((item) => item.route);
    expect(routes, isNot(contains(routeWhatChimp)));
  });

  test('multi-role navigation de-duplicates the WhatChimp module', () {
    final routes = modulesForRoles(const [
      'cx',
      'cto',
    ]).where((item) => item.route == routeWhatChimp).toList();
    expect(routes, hasLength(1));
  });
}
