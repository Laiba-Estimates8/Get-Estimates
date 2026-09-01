import 'package:app/features/estimates/shared/presentation/widgets/home_owner_marketplace_cta_button.dart';
import 'package:app/shared/presentation/responsive_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const data = ResponsivePageData(
    width: 375,
    height: 812,
    scaleX: 1,
    scaleY: 1,
    topOffset: 0,
    bottomOffset: 20,
  );

  testWidgets('invites the homeowner to find a fabricator', (tester) async {
    var tapped = false;

    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(375, 812),
        minTextAdapt: true,
        child: MaterialApp(
          home: Scaffold(
            body: HomeOwnerMarketplaceCtaButton(
              data: data,
              posted: false,
              onPost: () => tapped = true,
            ),
          ),
        ),
      ),
    );

    expect(find.text('Find your fabricator'), findsOneWidget);
    expect(find.text('Post in Marketplace'), findsNothing);

    await tester.tap(find.byType(InkWell));
    expect(tapped, isTrue);
  });

  testWidgets('retains the disabled posted state', (tester) async {
    var tapped = false;

    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(375, 812),
        minTextAdapt: true,
        child: MaterialApp(
          home: Scaffold(
            body: HomeOwnerMarketplaceCtaButton(
              data: data,
              posted: true,
              onPost: () => tapped = true,
            ),
          ),
        ),
      ),
    );

    expect(find.text('Posted in Marketplace'), findsOneWidget);

    await tester.tap(find.byType(InkWell));
    expect(tapped, isFalse);
  });
}
