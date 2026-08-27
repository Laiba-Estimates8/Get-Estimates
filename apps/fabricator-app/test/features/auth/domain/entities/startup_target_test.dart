import 'package:app/core/router/app_router.dart';
import 'package:app/features/auth/domain/entities/startup_target.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('startup role routing', () {
    test('normalizes only supported persisted roles', () {
      expect(normalizeStartupAuthRole('fabricator'), 'fabricator');
      expect(normalizeStartupAuthRole(' ARCHITECT '), 'architect');
      expect(normalizeStartupAuthRole(null), isNull);
      expect(normalizeStartupAuthRole(''), isNull);
      expect(normalizeStartupAuthRole('designer'), isNull);
      expect(normalizeStartupAuthRole('homeowner'), isNull);
    });

    test('signed-out users without a valid role open role selection', () {
      expect(
        signedOutStartupDestinationForRole(null),
        StartupDestination.roleSelection,
      );
      expect(
        signedOutStartupDestinationForRole('unknown-role'),
        StartupDestination.roleSelection,
      );
    });

    test('signed-out users with a valid role open its guest home', () {
      expect(
        signedOutStartupDestinationForRole('fabricator'),
        StartupDestination.homePreview,
      );
      expect(
        signedOutStartupDestinationForRole('architect'),
        StartupDestination.homePreview,
      );
    });

    test('never-authenticated signed-out users replay onboarding', () {
      expect(
        resolveSignedOutStartupDestination(
          hasSeenOnboarding: true,
          hasAuthenticatedAccount: false,
          role: 'fabricator',
        ),
        StartupDestination.onboarding,
      );
      expect(
        resolveSignedOutStartupDestination(
          hasSeenOnboarding: false,
          hasAuthenticatedAccount: false,
          role: 'architect',
        ),
        StartupDestination.onboarding,
      );
    });

    test('logged-out account holders retain their guest routing', () {
      expect(
        resolveSignedOutStartupDestination(
          hasSeenOnboarding: true,
          hasAuthenticatedAccount: true,
          role: 'fabricator',
        ),
        StartupDestination.homePreview,
      );
      expect(
        resolveSignedOutStartupDestination(
          hasSeenOnboarding: true,
          hasAuthenticatedAccount: true,
          role: null,
        ),
        StartupDestination.roleSelection,
      );
    });

    test('startup role-selection destination maps to the existing chooser', () {
      expect(
        AppRouter.routeForStartupDestination(StartupDestination.roleSelection),
        AppRouter.roleSelection,
      );
    });
  });
}
