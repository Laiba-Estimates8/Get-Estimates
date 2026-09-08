import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/architects/domain/entities/designer_project.dart';
import 'package:app/features/architects/presentation/pages/designer_project_details_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('photo covers bottom inset and close clears the top inset', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1;
    tester.view.viewPadding = const FakeViewPadding(top: 59, bottom: 34);
    tester.view.padding = const FakeViewPadding(top: 59, bottom: 34);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetViewPadding);
    addTearDown(tester.view.resetPadding);
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(375, 812),
        builder: (_, child) => MaterialApp(
          builder: (context, child) => MediaQuery.removePadding(
            context: context,
            removeTop: true,
            child: child!,
          ),
          home: const DesignerProjectDetailsPage(
            project: DesignerProject(
              title: 'Residence',
              images: [
                'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+aX1sAAAAASUVORK5CYII=',
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(AspectRatio));
    await tester.pumpAndSettle();
    final bounds = tester.getRect(
      find.byKey(const ValueKey('project-photo-fullscreen')),
    );
    expect(bounds.top, 0);
    expect(bounds.bottom, 812);
    expect(
      tester.getTopLeft(find.byTooltip('Close photo')).dy,
      greaterThanOrEqualTo(67),
    );
    await tester.tap(find.byTooltip('Close photo'));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('project-photo-fullscreen')),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
  });
  testWidgets('project uses product-style details panel in both themes', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    for (final dark in [true, false]) {
      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(375, 812),
          builder: (_, child) => MaterialApp(
            theme: dark ? ThemeData.dark() : ThemeData.light(),
            home: const DesignerProjectDetailsPage(
              project: DesignerProject(
                title: 'Residence',
                description: 'Complete project description',
                location: 'Lahore',
                date: '2026',
                price: 'PKR 100',
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Project Details'), findsNothing);
      expect(find.byType(AspectRatio), findsOneWidget);
      final panel = tester.widget<Container>(
        find.byKey(const ValueKey('project-details-panel')),
      );
      expect(
        (panel.decoration as BoxDecoration).color,
        dark ? AppColors.darkSurface : Colors.white,
      );
      expect(
        tester.widget<Text>(find.text('Residence')).style?.color,
        dark ? AppColors.darkText : Colors.black,
      );
      expect(find.text('Complete project description'), findsOneWidget);
      expect(find.text('Lahore'), findsOneWidget);
      expect(find.text('PKR 100'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });
}
