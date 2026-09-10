import 'package:app/features/shell/presentation/widgets/fabricator_back_title_header_row.dart';
import 'package:app/shared/widgets/responsive_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('uses the elevated Homeowner back-chip styling', (tester) async {
    var backPressed = false;

    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(375, 812),
        child: MaterialApp(
          home: Scaffold(
            body: ResponsivePage(
              designWidth: 375,
              designHeight: 812,
              builder: (context, data) => Padding(
                padding: const EdgeInsets.all(16),
                child: FabricatorBackTitleHeaderRow(
                  data: data,
                  title: 'Inspiration Gallery',
                  onBack: () => backPressed = true,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final elevatedChip = tester
        .widgetList<Container>(find.byType(Container))
        .where((container) {
          final decoration = container.decoration;
          return decoration is BoxDecoration &&
              decoration.color == const Color(0xF7FFFFFF) &&
              (decoration.boxShadow?.isNotEmpty ?? false);
        });

    expect(elevatedChip, hasLength(1));
    await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
    expect(backPressed, isTrue);
  });
}
