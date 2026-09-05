import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:app/features/architect_workspace/domain/design_upload.dart';
import 'package:app/features/architect_workspace/presentation/pages/architect_design_library_page.dart';
import 'package:app/features/architect_workspace/presentation/pages/architect_design_upload_page.dart';
import 'package:app/features/architect_workspace/presentation/widgets/architect_description_editor.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class Repository implements DesignUploadRepository {
  int attempts = 0;
  DesignUploadDraft? saved;
  @override
  Future<void> submit(DesignUploadDraft draft) async {
    attempts++;
    if (attempts == 1) throw StateError('offline');
    saved = draft;
  }
}

void main() {
  testWidgets(
    'Edit opens full prefilled form, preserves identity and retries',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final repository = Repository();
      const initial = DesignUploadDraft(
        documentId: 'existing-id',
        title: 'Courtyard',
        description: 'Original story',
        categoryId: 'main_gate',
        paths: ['/photo.jpg'],
        keywords: ['Lahore'],
      );
      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(390, 844),
          builder: (_, child) => MaterialApp(
            home: Scaffold(
              body: SizedBox(
                width: 340,
                height: 360,
                child: ArchitectDesignCard(
                  index: 0,
                  name: 'Courtyard',
                  documentId: 'existing-id',
                  status: 'pending',
                  url: '',
                  description: 'Original story',
                  createdAt: DateTime(2026),
                  initial: initial,
                  submitDesign: SubmitDesignUpload(repository),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Design actions'));
      await tester.pumpAndSettle();
      expect(find.text('Delete design'), findsOneWidget);
      await tester.tap(find.text('Edit design'));
      await tester.pumpAndSettle();
      expect(find.byType(ArchitectDesignUploadPage), findsOneWidget);
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('design-category')),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Courtyard'), findsOneWidget);
      expect(find.byKey(const ValueKey('design-category')), findsOneWidget);
      expect(find.byType(ArchitectDescriptionEditor), findsOneWidget);
      final save = find.text('Save changes');
      await tester.scrollUntilVisible(
        save,
        400,
        scrollable: find.byType(Scrollable).first,
      );
      await Scrollable.ensureVisible(tester.element(save), alignment: 0.5);
      await tester.pumpAndSettle();
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(find.textContaining('could not finish'), findsOneWidget);
      await tester.scrollUntilVisible(
        save,
        400,
        scrollable: find.byType(Scrollable).first,
      );
      await Scrollable.ensureVisible(tester.element(save), alignment: 0.5);
      await tester.pumpAndSettle();
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(find.text('Changes saved!'), findsOneWidget);
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(repository.saved?.documentId, 'existing-id');
      expect(repository.saved?.title, 'Courtyard');
      expect(repository.saved?.paths, ['/photo.jpg']);
      expect(repository.saved?.keywords, ['Lahore']);
      expect(find.byType(ArchitectDesignUploadPage), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
