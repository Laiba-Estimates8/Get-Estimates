import 'package:app/features/app_measurement/presentation/widgets/meta_measurement_preferences.dart';
import 'package:app/features/app_measurement/data/meta_measurement_repository_impl.dart';
import 'package:app/features/launch_promotion/presentation/widgets/launch_promotion_dialog.dart';
import 'package:app/features/launch_promotion/presentation/widgets/launch_promotion_host.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'optional choice precedes promotion and decline sends no events',
    (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      SharedPreferences.setMockInitialValues({});
      final metaCalls = <String>[];
      const channel = MethodChannel('flutter.oddbit.id/facebook_app_events');
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
        call,
      ) async {
        metaCalls.add(call.method);
        return null;
      });
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          channel,
          null,
        ),
      );
      final router = GoRouter(
        initialLocation: '/home',
        routes: [
          GoRoute(
            path: '/home',
            builder: (_, _) => const Scaffold(body: Text('Home')),
          ),
          GoRoute(
            path: '/designs',
            builder: (_, _) => const Scaffold(body: Text('Designs')),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(
          routerConfig: router,
          builder: (context, child) => LaunchPromotionHost(
            router: router,
            homePath: '/home',
            explorePath: '/designs',
            beforePromotion: (context) => showMetaMeasurementPreferences(
              context,
              onlyIfUndecided: true,
              repository: MetaMeasurementRepositoryImpl(enabled: true),
            ),
            child: child!,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Ad measurement'), findsOneWidget);
      expect(find.byType(LaunchPromotionDialog), findsNothing);
      await tester.tap(find.text('Not now'));
      await tester.pumpAndSettle();
      expect(find.text('Ad measurement'), findsNothing);
      expect(find.byType(LaunchPromotionDialog), findsOneWidget);
      expect(metaCalls, isEmpty);
      expect(
        (await SharedPreferences.getInstance()).getBool(
          'meta.appMeasurementConsent.v1',
        ),
        false,
      );
      await tester.tap(find.byTooltip('Close promotion'));
      await tester.pumpAndSettle();
      expect(find.text('Home'), findsOneWidget);
      debugDefaultTargetPlatformOverride = null;
    },
  );
}
