import 'package:app/core/router/app_router.dart';
import 'package:app/features/auth/domain/entities/auth_sign_up_draft.dart';
import 'package:app/features/auth/presentation/pages/role_selection_page.dart';
import 'package:app/features/auth/presentation/widgets/architect_auth_gate.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('resolveArchitectProtectedAccess', () {
    test('requires verification when no submission exists', () {
      expect(
        resolveArchitectProtectedAccess(null),
        ArchitectProtectedAccess.verificationRequired,
      );
    });

    test('keeps pending accounts out of protected screens', () {
      expect(
        resolveArchitectProtectedAccess('verification_pending'),
        ArchitectProtectedAccess.pending,
      );
    });

    test('grants protected screens only after approval', () {
      expect(
        resolveArchitectProtectedAccess('approved'),
        ArchitectProtectedAccess.approved,
      );
    });
  });

  test('only Architect profile destinations bypass verification', () {
    expect(isArchitectViewOnlyDestination(3), isTrue);
    expect(isArchitectViewOnlyDestination(10), isTrue);
    expect(isArchitectViewOnlyDestination(1), isFalse);
    expect(isArchitectViewOnlyDestination(2), isFalse);
    expect(isArchitectViewOnlyDestination(5), isFalse);
  });

  test('selected Architect dashboard role wins during post-OTP return', () {
    expect(
      resolveArchitectGateRole(
        localRole: 'architect',
        firebaseRole: 'fabricator',
        allowGuest: true,
      ),
      'architect',
    );
  });

  test('role selection opens the matching guest dashboard', () {
    expect(
      landingRouteForSelectedRole(AuthUserRole.architect),
      AppRouter.architectWorkspace,
    );
    expect(
      landingRouteForSelectedRole(AuthUserRole.fabricator),
      AppRouter.fabricatorInterface,
    );
    expect(ArchitectAuthGate.signInRouteName, AppRouter.loginSignupSixSignIn);
  });

  testWidgets(
    'role choices remain visible without overflow on a small screen',
    (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const MaterialApp(home: RoleSelectionPage()));
      await tester.pumpAndSettle();

      expect(find.text('Choose Your Role'), findsOneWidget);
      expect(find.text('Select what describes you best'), findsOneWidget);
      expect(find.text('Home Owner'), findsNothing);
      expect(find.text('Fabricator'), findsOneWidget);
      expect(find.text('Designer'), findsOneWidget);
      expect(
        find.text('I provide fabrication and installation services'),
        findsOneWidget,
      );
      expect(
        find.text('I provide architecture and interior design services'),
        findsOneWidget,
      );
      expect(find.byType(InkWell), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    },
  );
}
