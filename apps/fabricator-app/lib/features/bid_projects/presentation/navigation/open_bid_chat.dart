import 'package:app/core/router/app_router.dart';
import 'package:app/core/router/route_payloads.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

Future<void> openBidProjectChat(
  BuildContext context, {
  required String bidProjectId,
  required String vendorId,
  required String peerTitle,
}) async {
  if (bidProjectId.trim().isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Project is not available for chat yet.')),
    );
    return;
  }

  context.pushNamed(
    AppRouter.fabricatorBidChat,
    extra: BidChatRoutePayload(
      bidProjectId: bidProjectId.trim(),
      vendorId: vendorId.trim(),
      peerTitle: peerTitle.trim().isNotEmpty ? peerTitle.trim() : 'Chat',
    ),
  );
}
