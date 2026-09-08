import 'package:app/features/launch_promotion/presentation/widgets/launch_promotion_dialog.dart';
import 'package:app/features/launch_promotion/presentation/widgets/launch_promotion_host.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  Future<GoRouter> mount(
    WidgetTester tester, {
    String initial = '/home',
    TargetPlatform? platform,
  }) async {
    final router = GoRouter(
      initialLocation: initial,
      routes: [
        for (final path in ['/intro', '/home', '/designs'])
          GoRoute(
            path: path,
            builder: (_, _) => Scaffold(body: Center(child: Text(path))),
          ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: router,
        theme: ThemeData(platform: platform),
        builder: (_, child) => LaunchPromotionHost(
          router: router,
          homePath: '/home',
          explorePath: '/designs',
          child: child!,
        ),
      ),
    );
    await tester.pumpAndSettle();
    return router;
  }

  testWidgets(
    'launch waits for home, closes, and does not repeat on navigation',
    (tester) async {
      final router = await mount(tester, initial: '/intro');
      expect(find.byType(LaunchPromotionDialog), findsNothing);
      router.go('/home');
      await tester.pumpAndSettle();
      expect(find.byType(LaunchPromotionDialog), findsOneWidget);
      await tester.tap(find.byTooltip('Close promotion'));
      await tester.pumpAndSettle();
      router.go('/designs');
      await tester.pumpAndSettle();
      router.go('/home');
      await tester.pumpAndSettle();
      expect(find.byType(LaunchPromotionDialog), findsNothing);
    },
  );

  testWidgets('action dismisses promotion and opens designs', (tester) async {
    await mount(tester);
    await tester.tap(find.text('Explore designs'));
    await tester.pumpAndSettle();
    expect(find.byType(LaunchPromotionDialog), findsNothing);
    expect(find.text('/designs'), findsOneWidget);
  });

  testWidgets(
    'background reopen repeats, inactive does not, visible dialog never duplicates',
    (tester) async {
      await mount(tester);
      await tester.tap(find.byTooltip('Close promotion'));
      await tester.pumpAndSettle();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(find.byType(LaunchPromotionDialog), findsNothing);
      for (var i = 0; i < 2; i++) {
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pumpAndSettle();
        expect(find.byType(LaunchPromotionDialog), findsOneWidget);
      }
      await tester.tap(find.byTooltip('Close promotion'));
      await tester.pumpAndSettle();
      expect(find.byType(LaunchPromotionDialog), findsNothing);
    },
  );

  testWidgets('system back dismisses the promotion', (tester) async {
    await mount(tester);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(LaunchPromotionDialog), findsNothing);
  });

  testWidgets('small screen and large text keep close and action reachable', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await mount(tester);
    expect(tester.takeException(), isNull);
    expect(find.byTooltip('Close promotion').hitTestable(), findsOneWidget);
    expect(find.text('Explore designs').hitTestable(), findsOneWidget);
  });

  for (final size in [const Size(402, 874), const Size(411, 914)]) {
    testWidgets('promotion keeps matching portrait proportions at $size', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await mount(tester);

      final card = tester.getRect(
        find.byKey(const ValueKey('launch-promotion-card')),
      );
      final action = tester.getRect(
        find.widgetWithText(FilledButton, 'Explore designs'),
      );
      expect(card.width / card.height, closeTo(0.7, 0.001));
      expect(action.top, greaterThan(card.bottom));
      expect(action.bottom, lessThan(size.height - 20));
      expect(find.text('Your dream\nhome\nstarts here.'), findsOneWidget);
      expect(find.byTooltip('Close promotion').hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Android matches iOS promotion size and vertical position', (
    tester,
  ) async {
    Future<(Rect, Rect)> geometry(Size size, TargetPlatform platform) async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      await mount(tester, platform: platform);
      final card = tester.getRect(
        find.byKey(const ValueKey('launch-promotion-card')),
      );
      final action = tester.getRect(
        find.widgetWithText(FilledButton, 'Explore designs'),
      );
      await tester.tap(find.byTooltip('Close promotion'));
      await tester.pumpAndSettle();
      return (card, action);
    }

    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final ios = await geometry(const Size(402, 874), TargetPlatform.iOS);
    final android = await geometry(
      const Size(411, 914),
      TargetPlatform.android,
    );

    expect(android.$1.width, closeTo(ios.$1.width, 0.01));
    expect(android.$1.height, closeTo(ios.$1.height, 0.01));
    expect(android.$2.width, closeTo(ios.$2.width, 0.01));
    expect(android.$2.height, closeTo(ios.$2.height, 0.01));
    expect(android.$1.top, closeTo(ios.$1.top, 1));
    expect(android.$2.top, closeTo(ios.$2.top, 1));
    expect(tester.takeException(), isNull);
  });
}
