import 'package:app/app/app_navigator.dart';
import 'package:app/app/router/app_router.dart';
import 'package:app/core/utils/app_debug_log.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

const kHomeOwnerNotificationAction = 'action';
const kNotificationActionEstimateSaved = 'estimate_saved';
const kNotificationActionProjectPosted = 'project_posted';
const kNotificationActionFabricatorChat = 'fabricator_chat';
const kNotificationActionSupportChat = 'support_chat';
const kNotificationActionBidReceived = 'bid_received';
const kHomeOwnerEstimateHighlightIdArg = 'highlightId';

Future<String?> resolveEstimateSavedHighlightId(
  String userId,
  Map<String, dynamic> data,
) async {
  var docId = (data['savedEstimateDocId'] ?? '').toString().trim();
  if (docId.isNotEmpty) return docId;

  final designId = (data['designId'] ?? '').toString().trim();
  if (designId.isNotEmpty) return '${userId}_$designId';

  final message = (data['message'] ?? data['body'] ?? '').toString();
  final quoted = _extractQuotedEstimateTitle(message);
  if (quoted == null || quoted.isEmpty) return null;

  final query = await FirebaseFirestore.instance
      .collection('saved_estimates')
      .where('userId', isEqualTo: userId)
      .limit(40)
      .get();
  for (final doc in query.docs) {
    final title = (doc.data()['title'] ?? '').toString();
    if (title == quoted) return doc.id;
  }
  return null;
}

Future<void> navigateFromHomeOwnerNotificationPayload(
  Map<String, dynamic> data,
) async {
  Future<void> attempt() async {
    final context = AppNavigator.key.currentContext;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (context == null || !context.mounted) {
      appDebugLog(
        '[navigateFromHomeOwnerNotificationPayload] no navigator context',
      );
      return;
    }
    if (uid == null) {
      appDebugLog(
        '[navigateFromHomeOwnerNotificationPayload] user not signed in',
      );
      return;
    }
    await navigateFromHomeOwnerNotificationData(
      context,
      userId: uid,
      data: data,
    );
  }

  WidgetsBinding.instance.addPostFrameCallback((_) => attempt());
}

Future<void> navigateFromHomeOwnerNotificationData(
  BuildContext context, {
  required String userId,
  required Map<String, dynamic> data,
}) async {
  if (!context.mounted) return;

  final action = (data[kHomeOwnerNotificationAction] ?? '').toString().trim();
  final titleLower = (data['title'] ?? '').toString().toLowerCase();

  if (action == kNotificationActionProjectPosted ||
      titleLower.contains('project posted')) {
    await Navigator.of(context).pushNamed(AppRouter.homeOwnerProjects);
    return;
  }

  if (action == kNotificationActionBidReceived ||
      titleLower.contains('new bid on your project')) {
    await Navigator.of(context).pushNamed(AppRouter.homeOwnerProjectBids);
    return;
  }

  if (action == kNotificationActionFabricatorChat) {
    final bidProjectId = (data['bidProjectId'] ?? '').toString().trim();
    final vendorId = (data['vendorId'] ?? '').toString().trim();
    if (bidProjectId.isEmpty || vendorId.isEmpty) {
      await Navigator.of(context).pushNamed(AppRouter.homeOwnerChatThreads);
      return;
    }
    await Navigator.of(context).pushNamed(
      AppRouter.homeOwnerBidVendorChat,
      arguments: {
        'bidProjectId': bidProjectId,
        'vendorId': vendorId,
        'peerTitle': (data['peerTitle'] ?? 'Chat').toString(),
      },
    );
    return;
  }

  if (action == kNotificationActionSupportChat) {
    await Navigator.of(context).pushNamed(
      AppRouter.homeOwnerLiveChat,
      arguments: const {'mode': 'support'},
    );
    return;
  }

  final isEstimateSaved =
      action == kNotificationActionEstimateSaved ||
      titleLower.contains('estimate saved');
  if (isEstimateSaved) {
    final highlightId = await resolveEstimateSavedHighlightId(userId, data);
    if (!context.mounted) return;
    final args = <String, dynamic>{};
    if (highlightId != null && highlightId.isNotEmpty) {
      args[kHomeOwnerEstimateHighlightIdArg] = highlightId;
    }
    await Navigator.of(context).pushNamed(
      AppRouter.homeOwnerEstimates,
      arguments: args.isEmpty ? null : args,
    );
    return;
  }

  if (context.mounted) {
    await Navigator.of(context).pushNamed(AppRouter.homeOwnerInterface);
  }
}

String? _extractQuotedEstimateTitle(String message) {
  var match = RegExp(r'Your estimate "([^"]+)"').firstMatch(message);
  if (match != null) return match.group(1);
  match = RegExp(r"Your estimate '([^']+)'").firstMatch(message);
  return match?.group(1);
}
