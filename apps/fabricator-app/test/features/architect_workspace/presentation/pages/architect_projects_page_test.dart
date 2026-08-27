import 'package:app/features/architect_workspace/presentation/pages/architect_projects_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('My Projects title is centered and black on a phone screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: ArchitectProjectsPage())),
    );
    await tester.pumpAndSettle();

    final title = find.text('My Projects');
    final titleWidget = tester.widget<Text>(title);
    expect(tester.getCenter(title).dx, closeTo(180, 2));
    expect(titleWidget.style?.color, Colors.black);
    expect(find.byType(RefreshIndicator), findsOneWidget);
    expect(find.text('Sync projects'), findsNothing);
    final list = tester.widget<ListView>(find.byType(ListView));
    expect(list.physics, isA<AlwaysScrollableScrollPhysics>());
    expect(tester.takeException(), isNull);
  });
}
