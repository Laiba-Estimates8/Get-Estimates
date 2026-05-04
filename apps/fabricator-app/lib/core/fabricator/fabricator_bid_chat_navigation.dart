import 'package:app/app/router/app_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

void openFabricatorBidVendorChat(
  BuildContext context, {
  required String bidProjectId,
  required String peerTitle,
}) {
  final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
  if (uid.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Sign in to chat.')),
    );
    return;
  }
  if (bidProjectId.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Project is not available for chat yet.')),
    );
    return;
  }
  final title = peerTitle.trim().isNotEmpty ? peerTitle.trim() : 'Chat';
  Navigator.of(context).pushNamed(
    AppRouter.fabricatorBidChat,
    arguments: {
      'bidProjectId': bidProjectId,
      'vendorId': uid,
      'peerTitle': title,
    },
  );
}
