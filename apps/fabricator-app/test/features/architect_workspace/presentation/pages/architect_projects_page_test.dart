import 'package:app/features/architect_workspace/presentation/pages/architect_projects_page.dart';
import 'package:app/features/architect_workspace/data/architect_workspace_store.dart';
import 'package:app/features/architect_workspace/application/project_upload_use_cases.dart';
import 'package:app/features/architect_workspace/domain/project_uploads.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _Workspace extends Mock implements ArchitectWorkspaceStore {
  @override
  Future<void> load() async {}
  @override
  List<ArchitectProjectItem> get projects => const [];
  @override
  String? get syncError => null;
  @override
  bool get pendingChanges => false;
  @override
  bool get isLoading => false;
}

class _Uploads extends Mock implements ProjectUploadsRepository {
  @override
  Stream<List<PendingProjectUpload>> watch() => Stream.value(const []);
}

void main() {
  testWidgets('My Projects title is centered and black on a phone screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ArchitectProjectsPage(
            workspace: _Workspace(),
            uploadActions: ProjectUploadUseCases(_Uploads()),
          ),
        ),
      ),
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
