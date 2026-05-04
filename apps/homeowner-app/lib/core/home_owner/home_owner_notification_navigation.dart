import 'package:app/app/app_navigator.dart';
import 'package:app/app/router/app_router.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

/// Firestore field on `notifications/*` for [navigateFromHomeOwnerNotificationData].
const kHomeOwnerNotificationAction = 'action';

/// Values for [kHomeOwnerNotificationAction].
const kNotificationActionEstimateSaved = 'estimate_saved';
const kNotificationActionProjectPosted = 'project_posted';
const kNotificationActionQuickSignInSetup = 'quick_sign_in_setup';
const kNotificationActionFabricatorChat = 'fabricator_chat';
const kNotificationActionSupportChat = 'support_chat';
const kNotificationActionBidReceived = 'bid_received';

/// Route / FCM payload argument for [HomeOwnerEstimatesPage] scroll + pulse.
const kHomeOwnerEstimateHighlightIdArg = 'highlightId';

/// Resolves a Firestore `saved_estimates` document id (or compatible id) for
/// highlighting on My Estimates after an estimate-saved notification.
Future<String?> resolveEstimateSavedHighlightId(
  String userId,
  Map<String, dynamic> data,
) async {
  var docId = (data['savedEstimateDocId'] ?? '').toString().trim();
  if (docId.isNotEmpty) return docId;

  final designId = (data['designId'] ?? '').toString().trim();
  if (designId.isNotEmpty) return '${userId}_$designId';

  final message =
      (data['message'] ?? data['body'] ?? '').toString();
  final quoted = _extractQuotedEstimateTitle(message);
  if (quoted == null || quoted.isEmpty) return null;

  final q = await FirebaseFirestore.instance
      .collection('saved_estimates')
      .where('userId', isEqualTo: userId)
      .limit(40)
      .get();
  for (final d in q.docs) {
    final m = d.data();
    final t = (m['title'] ?? '').toString();
    if (t == quoted) return d.id;
  }
  return null;
}

/// Routes from FCM / local notification payload using [AppNavigator.key].
///
/// Schedules on the next frame so [MaterialApp] and auth are ready (cold start).
Future<void> navigateFromHomeOwnerNotificationPayload(
  Map<String, dynamic> data,
) async {
  Future<void> attempt() async {
    final ctx = AppNavigator.key.currentContext;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (ctx == null || !ctx.mounted) {
      debugPrint(
        '[navigateFromHomeOwnerNotificationPayload] no navigator context',
      );
      return;
    }
    if (uid == null) {
      debugPrint(
        '[navigateFromHomeOwnerNotificationPayload] user not signed in',
      );
      return;
    }
    await navigateFromHomeOwnerNotificationData(ctx, userId: uid, data: data);
  }

  WidgetsBinding.instance.addPostFrameCallback((_) => attempt());
}

/// Opens the screen that matches this homeowner notification (saved estimate,
/// projects, profile, or Estimates tab as fallback).
Future<void> navigateFromHomeOwnerNotificationData(
  BuildContext context, {
  required String userId,
  required Map<String, dynamic> data,
}) async {
  if (!context.mounted) return;

  final action = (data[kHomeOwnerNotificationAction] ?? '').toString().trim();
  final title = (data['title'] ?? '').toString();
  final titleLower = title.toLowerCase();

  if (action == kNotificationActionQuickSignInSetup ||
      titleLower.contains('quick sign') ||
      titleLower.contains('safe sign')) {
    await Navigator.of(context).pushNamed(AppRouter.homeOwnerProfile);
    return;
  }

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
    final peerTitle = (data['peerTitle'] ?? 'Chat').toString();
    await Navigator.of(context).pushNamed(
      AppRouter.homeOwnerBidVendorChat,
      arguments: {
        'bidProjectId': bidProjectId,
        'vendorId': vendorId,
        'peerTitle': peerTitle,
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

  final isEstimateSaved = action == kNotificationActionEstimateSaved ||
      titleLower.contains('estimate saved');

  if (isEstimateSaved) {
    final highlightId =
        await resolveEstimateSavedHighlightId(userId, data);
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

/// Parses `Your estimate "Title" has been...` / similar.
String? _extractQuotedEstimateTitle(String message) {
  var m = RegExp(r'Your estimate "([^"]+)"').firstMatch(message);
  if (m != null) return m.group(1);
  m = RegExp(r"Your estimate '([^']+)'").firstMatch(message);
  return m?.group(1);
}
