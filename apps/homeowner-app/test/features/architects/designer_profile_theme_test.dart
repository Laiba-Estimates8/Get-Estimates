import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/architects/presentation/pages/homeowner_architect_profile_page.dart';
import 'package:app/shared/presentation/responsive_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

void main() {
  testWidgets('designer profile panels and text follow dark and light mode', (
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
            home: const HomeownerArchitectProfilePage(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final page = tester.widget<ResponsivePage>(find.byType(ResponsivePage));
      expect(
        page.backgroundColor,
        dark ? AppColors.darkBackground : const Color(0xFFF4F7FB),
      );
      expect(
        tester.widget<Text>(find.text('About')).style?.color,
        dark ? AppColors.darkText : const Color(0xFF17252B),
      );
      final panels = tester
          .widgetList<Container>(find.byType(Container))
          .map((c) => c.decoration)
          .whereType<BoxDecoration>();
      if (dark) {
        expect(
          panels.where(
            (p) =>
                p.color == Colors.white || p.color == const Color(0xFFEAF3F9),
          ),
          isEmpty,
        );
        expect(
          panels.where((p) => p.color == AppColors.darkSurface),
          isNotEmpty,
        );
      }
      expect(tester.takeException(), isNull);
    }
  });
}
