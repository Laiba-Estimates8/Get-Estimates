import 'package:app/core/router/app_router.dart';
import 'package:app/core/router/route_payloads.dart';
import 'package:app/features/bid_projects/presentation/navigation/open_bid_chat.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

class _OpenBidChatButton extends StatelessWidget {
  const _OpenBidChatButton({
    required this.bidProjectId,
    required this.vendorId,
    required this.peerTitle,
  });

  final String bidProjectId;
  final String vendorId;
  final String peerTitle;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: TextButton(
          onPressed: () {
            openBidProjectChat(
              context,
              bidProjectId: bidProjectId,
              vendorId: vendorId,
              peerTitle: peerTitle,
            );
          },
          child: const Text('Open chat'),
        ),
      ),
    );
  }
}

void main() {
  testWidgets('opens bid chat using typed route payloads from feature helper', (
    tester,
  ) async {
    BidChatRoutePayload? receivedPayload;
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => const _OpenBidChatButton(
            bidProjectId: 'project-7',
            vendorId: 'vendor-3',
            peerTitle: 'Customer',
          ),
        ),
        GoRoute(
          path: AppRouter.fabricatorBidChat,
          name: AppRouter.fabricatorBidChat,
          builder: (context, state) {
            receivedPayload = BidChatRoutePayload.fromObject(state.extra);
            return const Scaffold(body: Text('Chat page'));
          },
        ),
      ],
    );

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.tap(find.text('Open chat'));
    await tester.pumpAndSettle();

    expect(find.text('Chat page'), findsOneWidget);
    expect(receivedPayload, isNotNull);
    expect(receivedPayload!.bidProjectId, 'project-7');
    expect(receivedPayload!.vendorId, 'vendor-3');
    expect(receivedPayload!.peerTitle, 'Customer');
  });

  testWidgets('shows feedback instead of navigating when project id is empty', (
    tester,
  ) async {
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => const _OpenBidChatButton(
            bidProjectId: ' ',
            vendorId: 'vendor-3',
            peerTitle: 'Customer',
          ),
        ),
        GoRoute(
          path: AppRouter.fabricatorBidChat,
          name: AppRouter.fabricatorBidChat,
          builder: (context, state) => const Scaffold(body: Text('Chat page')),
        ),
      ],
    );

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.tap(find.text('Open chat'));
    await tester.pump();

    expect(find.text('Project is not available for chat yet.'), findsOneWidget);
    expect(find.text('Chat page'), findsNothing);
  });
}
