import 'package:go_router/go_router.dart';
import 'package:app/app/router/app_router.dart';
import 'package:app/core/fabricator/fabricator_access.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

Future<void> openFabricatorBidVendorChat(
  BuildContext context, {
  required String bidProjectId,
  required String peerTitle,
}) async {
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
  
  final userSnap = await FirebaseFirestore.instance
      .collection('users')
      .doc(uid)
      .get();
  if (!context.mounted) return;
  if (!isAllowedFabricatorUser(userSnap.data())) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('This screen is available for Fabricator accounts only.'),
      ),
    );
    return;
  }
  final title = peerTitle.trim().isNotEmpty ? peerTitle.trim() : 'Chat';
  if (!context.mounted) return;
  context.pushNamed(
    AppRouter.fabricatorBidChat,
    extra: {
      'bidProjectId': bidProjectId,
      'vendorId': uid,
      'peerTitle': title,
    },
  );
}


