import 'package:app/core/router/app_router.dart';
import 'package:app/core/localization/app_localizations.dart';
import 'package:app/features/profile/presentation/pages/fabricator_edit_profile_page.dart';
import 'package:app/features/profile/presentation/pages/fabricator_profile_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

Widget _buildTestApp() {
  final router = GoRouter(
    initialLocation: AppRouter.fabricatorProfile,
    routes: [
      GoRoute(
        path: AppRouter.fabricatorProfile,
        name: AppRouter.fabricatorProfile,
        builder: (context, state) => const FabricatorProfilePage(),
      ),
      GoRoute(
        path: AppRouter.fabricatorEditProfile,
        name: AppRouter.fabricatorEditProfile,
        builder: (context, state) => const FabricatorEditProfilePage(),
      ),
    ],
  );

  return ScreenUtilInit(
    designSize: const Size(360, 690),
    minTextAdapt: true,
    splitScreenMode: true,
    child: MaterialApp.router(
      debugShowCheckedModeBanner: false,
      routerConfig: router,
      localizationsDelegates: const [
        AppLocalizationsDelegate(),
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
    ),
  );
}

void main() {
  testWidgets('renders the fabricator profile screen', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_buildTestApp());
    await tester.pumpAndSettle();

    expect(find.text('Profile Settings'), findsOneWidget);
    expect(find.text('Fabricator'), findsOneWidget);
    expect(find.text('Contact Support'), findsOneWidget);
  });

  testWidgets('profile screen opens edit profile flow', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_buildTestApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.edit_outlined));
    await tester.pumpAndSettle();

    expect(find.text('Your name'), findsOneWidget);
    expect(find.text('Phone number'), findsOneWidget);
    expect(find.text('Save'), findsOneWidget);
  });
}

