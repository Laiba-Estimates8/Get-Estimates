import 'dart:typed_data';

import 'package:app/features/architect_workspace/presentation/widgets/architect_form_widgets.dart';
import 'package:cross_file/cross_file.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'minimal architect form controls remain tappable on a small screen',
    (tester) async {
      var backTaps = 0;
      var pickerTaps = 0;
      var saveTaps = 0;
      final controller = TextEditingController();
      addTearDown(controller.dispose);

      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(360, 690),
          minTextAdapt: true,
          splitScreenMode: true,
          child: MaterialApp(
            home: ArchitectFormPage(
              title: 'Test form',
              subtitle: 'Small-screen interaction check',
              onBack: () => backTaps++,
              children: [
                ArchitectFormSection(
                  title: 'Details',
                  child: Column(
                    children: [
                      ArchitectMediaPicker(count: 0, onTap: () => pickerTaps++),
                      const SizedBox(height: 12),
                      ArchitectFormField(
                        controller: controller,
                        label: 'Title',
                        hint: 'Project title',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                ArchitectPrimaryButton(
                  label: 'Save',
                  onPressed: () => saveTaps++,
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Add visuals'));
      await tester.enterText(find.byType(TextField), 'Courtyard house');
      await tester.ensureVisible(find.text('Save'));
      await tester.tap(find.text('Save'));
      await tester.ensureVisible(find.byIcon(Icons.arrow_back_ios_new_rounded));
      await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));

      expect(pickerTaps, 1);
      expect(saveTaps, 1);
      expect(backTaps, 1);
      expect(controller.text, 'Courtyard house');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('architect form can present a centered page title', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(360, 690),
        minTextAdapt: true,
        splitScreenMode: true,
        child: MaterialApp(
          home: ArchitectFormPage(
            title: 'My Services',
            subtitle: 'Service pricing',
            centerTitle: true,
            onBack: () {},
            children: const [SizedBox(height: 500)],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final titleCenter = tester.getCenter(find.text('My Services'));
    expect(titleCenter.dx, closeTo(180, 2));
    expect(find.byIcon(Icons.arrow_back_rounded), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('invalid project asset preview uses a safe fallback', (
    tester,
  ) async {
    final invalidImage = XFile.fromData(
      Uint8List.fromList(const [1, 2, 3, 4]),
      name: 'broken.jpg',
      mimeType: 'image/jpeg',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ArchitectSelectedAssets(
            files: [invalidImage],
            onRemove: (_) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.broken_image_outlined), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
