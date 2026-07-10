import 'dart:convert';

import 'package:app/app/router/app_router.dart';
import 'package:app/core/logging/homeowner_logger.dart';
import 'package:app/core/logging/route_logging.dart';
import 'package:app/features/checkout/data/stores/cart_store.dart';
import 'package:app/features/shell/presentation/widgets/home_owner_floating_cart_button.dart';
import 'package:app/shared/presentation/responsive_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late List<Map<String, dynamic>> payloads;
  late HomeownerRouteLoggingCoordinator coordinator;
  late int originalCartCount;

  setUp(() {
    coordinator = HomeownerRouteLoggingCoordinator.forTest();
    coordinator.debugResetState();
    payloads = <Map<String, dynamic>>[];
    HomeownerLogger.clearTrace();
    HomeownerLogger.testListener = (line) {
      payloads.add(_decodePayload(line));
    };
    originalCartCount = CartStore.instance.itemCountListenable.value;
  });

  tearDown(() {
    CartStore.instance.itemCountListenable.value = originalCartCount;
    HomeownerLogger.testListener = null;
    HomeownerLogger.clearTrace();
  });

  testWidgets(
    'keeps one trace id across shell route logging and floating cart action',
    (tester) async {
      const traceId = 'trace-shell-proof';
      final routeState = coordinator.startRoute(
        const RouteSettings(
          name: AppRouter.homeOwnerInterface,
          arguments: <String, Object?>{'traceId': traceId},
        ),
      );
      coordinator.completeRoute(routeState);

      CartStore.instance.itemCountListenable.value = 2;
      var tapped = false;

      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(360, 690),
          minTextAdapt: true,
          splitScreenMode: true,
          child: MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: HomeOwnerFloatingCartButton(
                  data: ResponsivePageData.fromConstraints(
                    context,
                    const BoxConstraints.tightFor(width: 360, height: 690),
                    designWidth: 375,
                    designHeight: 812,
                  ),
                  onTap: () {
                    tapped = true;
                  },
                ),
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();
      await tester.tap(find.byType(InkWell));
      await tester.pumpAndSettle();

      expect(tapped, isTrue);

      final tracedPayloads = payloads
          .where((payload) {
            final metadata = Map<String, dynamic>.from(
              payload['metadata'] as Map<String, dynamic>,
            );
            return metadata['traceId'] == traceId;
          })
          .toList(growable: false);

      expect(
        tracedPayloads.any(
          (payload) => payload['event'] == 'route_navigate_start',
        ),
        isTrue,
      );
      expect(
        tracedPayloads.any(
          (payload) => payload['event'] == 'route_navigate_complete',
        ),
        isTrue,
      );
      expect(
        tracedPayloads.any((payload) => payload['event'] == 'ui_action'),
        isTrue,
      );

      final uiActionPayload = tracedPayloads.firstWhere(
        (payload) => payload['event'] == 'ui_action',
      );
      final uiMetadata = Map<String, dynamic>.from(
        uiActionPayload['metadata'] as Map<String, dynamic>,
      );
      expect(uiMetadata['action'], 'shell_open_checkout_from_cart');
      expect(uiMetadata['cartCount'], 2);
      expect(uiMetadata['route'], AppRouter.homeOwnerCheckout);
    },
  );
}

Map<String, dynamic> _decodePayload(String line) {
  const prefix = '[HomeownerLog] ';
  final encoded = line.startsWith(prefix)
      ? line.substring(prefix.length)
      : line;
  return jsonDecode(encoded) as Map<String, dynamic>;
}
