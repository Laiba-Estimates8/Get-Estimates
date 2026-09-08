import 'dart:async';
import 'package:app/features/messaging/domain/entities/product_share.dart';
import 'package:app/features/messaging/domain/usecases/share_product_use_case.dart';
import 'package:app/features/messaging/presentation/cubit/product_share_cubit.dart';
import 'package:app/features/messaging/presentation/widgets/chat_product.dart';
import 'package:app/features/messaging/presentation/widgets/product_share_sheet.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:app/app/router/app_router.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:flutter_test/flutter_test.dart';

class _Repository implements ProductShareRepository {
  bool fail = false;
  int sends = 0;
  Completer<void>? pending;
  @override
  Future<List<ProductShareChat>> loadChats() async {
    if (fail) throw StateError('offline');
    return [chat];
  }

  @override
  Future<void> send(ProductShareChat chat, SharedProduct product) async {
    sends++;
    if (fail) throw StateError('denied');
    await pending?.future;
  }
}

const chat = ProductShareChat(id: 'chat', name: 'Designer', designer: true);
const product = SharedProduct(
  id: 'p1',
  designId: 'd1',
  title: 'Main gate',
  description: 'Steel gate',
  imageUrl: 'file:///private/image',
);

void main() {
  testWidgets('pending delivery never traps the user in the picker', (
    tester,
  ) async {
    final repo = _Repository()..pending = Completer<void>();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showProductShareSheet(
                context,
                product,
                useCase: ShareProductUseCase(repo),
              ),
              child: const Text('Share'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Share'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(ListTile));
    await tester.pump();
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Send product to'), findsNothing);
    repo.pending!.complete();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
  testWidgets('picker searches, sends, closes and confirms success', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetViewInsets);
    final repo = _Repository();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showProductShareSheet(
                context,
                product,
                useCase: ShareProductUseCase(repo),
              ),
              child: const Text('Share'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Share'));
    await tester.pumpAndSettle();
    expect(find.text('Send product to'), findsOneWidget);
    expect(
      tester.widget<Text>(find.text('Main gate')).style?.color,
      Colors.black,
    );
    expect(
      tester.widget<Text>(find.text('Send product to')).style?.color,
      AppColors.primaryGrStart,
    );
    expect(
      tester.widget<Icon>(find.byIcon(Icons.send_outlined)).color,
      AppColors.primaryGrStart,
    );
    expect(find.text('D'), findsOneWidget);
    expect(
      tester
          .widget<TextField>(find.byType(TextField))
          .decoration
          ?.enabledBorder,
      InputBorder.none,
    );
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'missing');
    await tester.pumpAndSettle();
    expect(find.text('No matching chats'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Designer');
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.byType(ListTile));
    await tester.pumpAndSettle();
    expect(repo.sends, 1);
    expect(find.text('Send product to'), findsNothing);
    expect(find.text('Product sent'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  test('snapshot never includes local paths', () {
    expect(product.toMap()['imageUrl'], '');
    expect(product.toMap()['id'], 'p1');
    expect(product.text, 'Shared product: Main gate');
  });
  test('loads existing conversations and recovers from failure', () async {
    final repo = _Repository()..fail = true;
    final cubit = ProductShareCubit(ShareProductUseCase(repo));
    await cubit.load();
    expect(cubit.state.error, isNotNull);
    repo.fail = false;
    await cubit.load();
    expect(cubit.state.chats, [chat]);
    expect(cubit.state.error, isNull);
    await cubit.close();
  });
  test('ignores repeated taps while sending and after success', () async {
    final repo = _Repository()..pending = Completer<void>();
    final cubit = ProductShareCubit(ShareProductUseCase(repo));
    final sending = cubit.send(chat, product);
    await cubit.send(chat, product);
    expect(repo.sends, 1);
    expect(cubit.state.sending, isTrue);
    repo.pending!.complete();
    await sending;
    await cubit.send(chat, product);
    expect(repo.sends, 1);
    expect(cubit.state.sent, isTrue);
    await cubit.close();
  });
  test('send error permits retry', () async {
    final repo = _Repository()..fail = true;
    final cubit = ProductShareCubit(ShareProductUseCase(repo));
    await cubit.send(chat, product);
    expect(cubit.state.error, isNotNull);
    expect(cubit.state.sending, isFalse);
    repo.fail = false;
    await cubit.send(chat, product);
    expect(cubit.state.sent, isTrue);
    await cubit.close();
  });
  testWidgets('black product title opens Inspiration Gallery product route', (
    tester,
  ) async {
    Map? arguments;
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, state) =>
              Scaffold(body: ChatProduct(product: product.toMap())),
        ),
        GoRoute(
          path: AppRouter.homeOwnerInspirationProductDetails,
          builder: (_, state) {
            arguments = state.extra as Map;
            return const Scaffold(body: Text('Gallery product page'));
          },
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    expect(
      tester.widget<Text>(find.text('Main gate')).style?.color,
      Colors.black,
    );
    await tester.tap(find.text('Main gate'));
    await tester.pumpAndSettle();
    expect(find.text('Gallery product page'), findsOneWidget);
    expect(arguments?['productId'], 'p1');
    expect(arguments?['designId'], 'product_p1');
    expect(arguments?['loadSharedProduct'], true);
    expect(tester.takeException(), isNull);
  });
}
