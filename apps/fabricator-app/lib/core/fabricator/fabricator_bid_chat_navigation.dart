import 'package:go_router/go_router.dart';
import 'package:app/core/router/app_router.dart';
import 'package:app/core/router/route_payloads.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

Future<void> openFabricatorBidVendorChat(
  BuildContext context, {
  required String bidProjectId,
  String? vendorId,
  required String peerTitle,
}) async {
  if (bidProjectId.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Project is not available for chat yet.')),
    );
    return;
  }
  final resolvedVendorId = (vendorId != null && vendorId.trim().isNotEmpty)
      ? vendorId.trim()
      : (FirebaseAuth.instance.currentUser?.uid ?? '');
  final title = peerTitle.trim().isNotEmpty ? peerTitle.trim() : 'Chat';
  context.pushNamed(
    AppRouter.fabricatorBidChat,
    extra: BidChatRoutePayload(
      bidProjectId: bidProjectId,
      vendorId: resolvedVendorId,
      peerTitle: title,
    ),
  );
}

