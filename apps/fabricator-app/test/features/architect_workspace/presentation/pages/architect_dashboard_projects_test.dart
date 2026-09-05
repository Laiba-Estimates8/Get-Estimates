import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app/features/architect_workspace/data/architect_workspace_store.dart';
import 'package:app/features/architect_workspace/presentation/widgets/architect_recent_projects.dart';

void main() {
  testWidgets('shows two latest projects and opens My Projects', (tester) async {
    var opened = false;
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: ArchitectRecentProjects(projects: const [
      ArchitectProjectItem(title: 'Oldest', client: '', status: 'Active'),
      ArchitectProjectItem(title: 'Second', client: '', status: 'Pending'),
      ArchitectProjectItem(title: 'Newest', client: '', status: 'Active'),
    ], onOpen: () => opened = true))));
    expect(find.text('Oldest'), findsNothing);
    expect(find.text('Latest 2'), findsOneWidget);
    expect(tester.getTopLeft(find.text('Newest')).dy, lessThan(tester.getTopLeft(find.text('Second')).dy));
    await tester.tap(find.text('Newest'));
    expect(opened, isTrue);
    expect(tester.takeException(), isNull);
  });
}
