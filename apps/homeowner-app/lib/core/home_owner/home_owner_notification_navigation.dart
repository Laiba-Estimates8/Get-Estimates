import 'package:app/app/router/app_router.dart';
import 'package:app/core/home_owner/saved_estimate_navigation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

/// Firestore field on `notifications/*` for [navigateFromHomeOwnerNotificationData].
const kHomeOwnerNotificationAction = 'action';

/// Values for [kHomeOwnerNotificationAction].
const kNotificationActionEstimateSaved = 'estimate_saved';
const kNotificationActionProjectPosted = 'project_posted';
const kNotificationActionQuickSignInSetup = 'quick_sign_in_setup';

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
  final message =
      (data['message'] ?? data['body'] ?? '').toString();
  final titleLower = title.toLowerCase();

  if (action == kNotificationActionQuickSignInSetup ||
      titleLower.contains('quick sign')) {
    await Navigator.of(context).pushNamed(AppRouter.homeOwnerProfile);
    return;
  }

  if (action == kNotificationActionProjectPosted ||
      titleLower.contains('project posted')) {
    await Navigator.of(context).pushNamed(AppRouter.homeOwnerProjects);
    return;
  }

  final isEstimateSaved = action == kNotificationActionEstimateSaved ||
      titleLower.contains('estimate saved');

  if (isEstimateSaved) {
    var docId = (data['savedEstimateDocId'] ?? '').toString().trim();
    if (docId.isEmpty) {
      final designId = (data['designId'] ?? '').toString().trim();
      if (designId.isNotEmpty) {
        docId = '${userId}_$designId';
      }
    }

    if (docId.isNotEmpty) {
      final snap = await FirebaseFirestore.instance
          .collection('saved_estimates')
          .doc(docId)
          .get();
      if (snap.exists && snap.data() != null && context.mounted) {
        final docMap = snap.data()!;
        await Navigator.of(context).pushNamed(
          savedEstimateDetailRoute(docMap),
          arguments: {
            ...savedEstimateDetailArguments(docMap),
            'viewingSavedEstimate': true,
            'savedEstimateFirestoreDocId': snap.id,
          },
        );
        return;
      }
    }

    final quoted = _extractQuotedEstimateTitle(message);
    if (quoted != null && quoted.isNotEmpty) {
      final q = await FirebaseFirestore.instance
          .collection('saved_estimates')
          .where('userId', isEqualTo: userId)
          .limit(40)
          .get();
      if (!context.mounted) return;
      for (final d in q.docs) {
        final m = d.data();
        final t = (m['title'] ?? '').toString();
        if (t == quoted) {
          if (!context.mounted) return;
          await Navigator.of(context).pushNamed(
            savedEstimateDetailRoute(m),
            arguments: {
              ...savedEstimateDetailArguments(m),
              'viewingSavedEstimate': true,
              'savedEstimateFirestoreDocId': d.id,
            },
          );
          return;
        }
      }
    }

    if (context.mounted) {
      await Navigator.of(context).pushNamed(AppRouter.homeOwnerEstimates);
    }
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
