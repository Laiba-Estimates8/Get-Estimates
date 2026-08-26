import 'package:app/features/auth/presentation/pages/role_selection_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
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
      expect(find.byType(InkWell), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    },
  );
}
