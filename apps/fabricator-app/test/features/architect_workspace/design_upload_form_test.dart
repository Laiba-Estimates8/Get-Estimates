import 'package:app/features/architect_workspace/presentation/widgets/architect_selection_field.dart';
import 'package:app/features/architect_workspace/domain/design_upload.dart';
import 'package:app/features/architect_workspace/presentation/pages/architect_design_upload_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class NoUpload implements DesignUploadRepository {
  @override
  Future<void> submit(DesignUploadDraft draft) async {}
}
void main() {
  testWidgets('mobile form exposes all categories and resets room dropdown safely', (tester) async {
    tester.view.physicalSize = const Size(360, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(ScreenUtilInit(designSize: const Size(390,844), builder: (_, child) => MaterialApp(home: ArchitectDesignUploadPage(
      onBack: () {}, onUploaded: () {}, submitDesign: SubmitDesignUpload(NoUpload()),
    ))));
    await tester.pumpAndSettle();
    final categoryFinder = find.byKey(const ValueKey('design-category'));
    await tester.ensureVisible(categoryFinder);
    await tester.tap(categoryFinder);
    await tester.pumpAndSettle();
    expect(find.text('Choose category'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);
    await tester.tap(find.byTooltip('Close picker'));
    await tester.pumpAndSettle();
    final category = tester.widget<ArchitectSelectionField>(categoryFinder);

    category.onChanged!('space_designer');
    await tester.pumpAndSettle();
    final spaceFinder = find.byKey(const ValueKey('subcategory-space_designer'));
    await tester.ensureVisible(spaceFinder);
    tester.widget<ArchitectSelectionField>(spaceFinder).onChanged!('bathroom');
    await tester.pumpAndSettle();
    expect(find.text('Powder room'), findsOneWidget);
    expect(find.text('Bathtub'), findsOneWidget);
    final chip = find.widgetWithText(FilterChip, 'Floating');
    await tester.ensureVisible(chip);
    await tester.pumpAndSettle();
    await tester.tap(chip); await tester.pumpAndSettle();
    expect(find.text('1 category tag(s) selected.'), findsOneWidget);
    tester.widget<ArchitectSelectionField>(categoryFinder).onChanged!('ceilings');
    await tester.pumpAndSettle();
    expect(find.text('0 category tag(s) selected.'), findsOneWidget);
    expect(find.text('Required before submitting: subcategory.'), findsOneWidget);
    expect(find.text('Powder room'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}

