import 'package:app/core/router/app_router.dart';
import 'package:app/features/messaging/presentation/widgets/chat_product.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  testWidgets('shared card opens canonical details, not a preview dialog', (
    tester,
  ) async {
    Map<String, dynamic>? payload;
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(
            body: ChatProduct(product: {'id': 'p1', 'title': 'Window'}),
          ),
        ),
        GoRoute(
          path: AppRouter.fabricatorInspirationProductDetails,
          builder: (_, state) {
            payload = state.extra as Map<String, dynamic>;
            return const Scaffold(body: Text('Product detail'));
          },
        ),
      ],
    );
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.tap(find.text('Window'));
    await tester.pumpAndSettle();
    expect(find.text('Product detail'), findsOneWidget);
    expect(find.byType(Dialog), findsNothing);
    expect(payload?['designId'], 'product_p1');
    await tester.pumpWidget(const SizedBox());
    router.dispose();
  });
}
