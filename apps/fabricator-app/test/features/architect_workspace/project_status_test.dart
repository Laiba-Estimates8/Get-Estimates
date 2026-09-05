import 'package:app/features/architect_workspace/presentation/pages/architect_projects_page.dart';
import 'package:app/features/architect_workspace/presentation/pages/architect_design_preview_page.dart';
import 'package:app/features/architect_workspace/data/architect_workspace_store.dart';
import 'package:app/features/architect_workspace/application/project_upload_use_cases.dart';
import 'package:app/features/architect_workspace/domain/project_uploads.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

const image =
    'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+aH1kAAAAASUVORK5CYII=';

class Workspace extends Mock implements ArchitectWorkspaceStore {
  @override
  Future<void> load() async {}
  @override
  List<ArchitectProjectItem> get projects => const [
    ArchitectProjectItem(
      id: 'one',
      title: 'Active home',
      client: 'Lahore',
      description: 'Courtyard home',
      status: 'Active',
      assetUrls: [image],
    ),
    ArchitectProjectItem(
      id: 'two',
      title: 'Pending home',
      client: 'Lahore',
      description: 'Garden home',
      status: 'Pending',
      assetUrls: [image],
    ),
    ArchitectProjectItem(
      id: 'three',
      title: 'Finished home',
      client: 'Lahore',
      description: 'Completed home',
      status: 'Completed',
      assetUrls: [image],
    ),
  ];
  @override
  String? get syncError => null;
  @override
  bool get pendingChanges => false;
  @override
  bool get isLoading => false;
}

class Uploads extends Mock implements ProjectUploadsRepository {
  final drafts = <ProjectUploadDraft>[];
  @override
  Stream<List<PendingProjectUpload>> watch() => Stream.value(const []);
  @override
  String captureSession() => 'owner-session';
  @override
  Future<void> enqueue(ProjectUploadDraft draft) async {
    drafts.add(draft);
  }
}

void main() {
  test('legacy statuses remain grouped without losing closed projects', () {
    expect(architectProjectStatus(' Planning '), 'Pending');
    expect(architectProjectStatus('active'), 'Active');
    expect(architectProjectStatus('completed'), 'Closed');
    final pending = mergeProjectUpload(
      workspace: {},
      project: {'id': 'one', 'status': 'Pending'},
      baseProject: null,
      operationId: 'initial',
    )!;
    expect((pending['projects'] as List).single['status'], 'Pending');
    final base = Map<String, dynamic>.from(
      (pending['projects'] as List).single,
    );
    final active = mergeProjectUpload(
      workspace: pending,
      project: {...base, 'status': 'Active'},
      baseProject: base,
      operationId: 'edit',
    )!;
    expect((active['projects'] as List).single['status'], 'Active');
    expect(active['revision'], 2);
  });
  testWidgets(
    'tabs filter saved status, double tap previews, Edit saves selected status',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final uploads = Uploads();
      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(390, 844),
          builder: (_, child) => MaterialApp(
            home: Scaffold(
              body: ArchitectProjectsPage(
                workspace: Workspace(),
                uploadActions: ProjectUploadUseCases(uploads),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Active home'), findsOneWidget);
      expect(find.text('Pending home'), findsNothing);
      await tester.tap(find.text('Active home'));
      await tester.pump(const Duration(milliseconds: 70));
      await tester.tap(find.text('Active home'));
      await tester.pumpAndSettle();
      expect(find.byType(ArchitectDesignPreviewPage), findsOneWidget);
      await tester.tap(find.byTooltip('Back to My Projects'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pending'));
      await tester.pumpAndSettle();
      expect(find.text('Pending home'), findsOneWidget);
      expect(find.text('Active home'), findsNothing);
      await tester.tap(find.text('Closed'));
      await tester.pumpAndSettle();
      expect(find.text('Finished home'), findsOneWidget);
      await tester.tap(find.text('Active'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, 'Edit'));
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();
      expect(find.text('Edit project'), findsOneWidget);
      final radio = find.byType(RadioGroup<String>);
      await tester.ensureVisible(radio);
      await tester.pumpAndSettle();
      tester.widget<RadioGroup<String>>(radio).onChanged('Pending');
      await tester.pumpAndSettle();
      final save = find.text('Save project');
      await tester.ensureVisible(save);
      await tester.pumpAndSettle();
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(find.text('Changes saved!'), findsOneWidget);
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(uploads.drafts.single.sessionKey, 'owner-session');
      expect(uploads.drafts.single.project['status'], 'Pending');
      expect(uploads.drafts.single.baseProject!['status'], 'Active');
      expect(find.text('Pending home'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
