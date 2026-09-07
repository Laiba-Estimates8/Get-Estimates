import 'package:app/app/app_navigator.dart';
import 'package:app/app/router/app_router.dart';
import 'package:app/core/logging/homeowner_logger.dart';
import 'package:app/features/auth/application/use_cases/homeowner_auth_session_use_case.dart';
import 'package:app/features/notifications/data/repositories/homeowner_notifications_repository.dart';
import 'package:app/features/notifications/domain/entities/homeowner_notification_payload.dart';
import 'package:flutter/material.dart';
// Deferred for future release: homeowner story deep-link package is temporarily disabled.
// import 'package:get_estimates_stories/get_estimates_stories.dart';

final HomeownerNotificationsRepository _notificationsRepository =
    HomeownerNotificationsRepository();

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
  return _notificationsRepository.findSavedEstimateIdByTitle(
    userId: userId,
    title: quoted,
  );
}

Future<void> navigateFromHomeOwnerNotificationPayload(
  Map<String, dynamic> data,
) async {
  final traceId = HomeownerLogger.ensureTraceId('notify');
  Future<void> attempt() async {
    final context = AppNavigator.key.currentContext;
    final uid = HomeownerAuthSessionUseCase.instance.authenticatedUser?.uid;
    if (context == null || !context.mounted) {
      HomeownerLogger.warning('notification_navigation_skipped_no_context', {
        'feature': 'notifications',
        'route': 'homeowner_notification_navigation',
        'traceId': traceId,
        'payloadKeys': data.keys.toList(),
      });
      return;
    }
    if (uid == null) {
      HomeownerLogger.warning('notification_navigation_skipped_unsigned_user', {
        'feature': 'notifications',
        'route': 'homeowner_notification_navigation',
        'traceId': traceId,
        'payloadKeys': data.keys.toList(),
      });
      return;
    }
    HomeownerLogger.info('notification_navigation_begin', {
      'feature': 'notifications',
      'route': 'homeowner_notification_navigation',
      'traceId': traceId,
      'uid': uid,
      'payloadKeys': data.keys.toList(),
      'action': data['action']?.toString(),
    });
    await navigateFromHomeOwnerNotificationData(
      context,
      userId: uid,
      data: data,
    );
  }

  WidgetsBinding.instance.addPostFrameCallback((_) => attempt());
  WidgetsBinding.instance.ensureVisualUpdate();
}

Future<void> navigateFromHomeOwnerNotificationData(
  BuildContext context, {
  required String userId,
  required Map<String, dynamic> data,
}) async {
  if (!context.mounted) return;

  final payload = HomeownerNotificationPayload.fromMap(data);
  final action = payload.action;
  if (data['action'] == 'announcement') {
    await AppRouter.push(context, AppRouter.homeOwnerNotification);
    return;
  }
  final titleLower = (data['title'] ?? '').toString().toLowerCase();
  HomeownerLogger.info('notification_navigation_resolved_action', {
    'feature': 'notifications',
    'route': 'homeowner_notification_navigation',
    'traceId': HomeownerLogger.ensureTraceId('notify'),
    'uid': userId,
    'action': action.name,
    'titleLower': titleLower,
  });

  if (action == HomeownerNotificationAction.projectPosted ||
      titleLower.contains('project posted')) {
    await AppRouter.push(context, AppRouter.homeOwnerProjects);
    return;
  }

  if (action == HomeownerNotificationAction.bidReceived ||
      titleLower.contains('new bid on your project')) {
    await AppRouter.push(context, AppRouter.homeOwnerProjectBids);
    return;
  }

  if (action == HomeownerNotificationAction.fabricatorChat) {
    final bidProjectId = payload.bidProjectId;
    final vendorId = payload.vendorId;
    if (bidProjectId.isEmpty || vendorId.isEmpty) {
      await AppRouter.push(context, AppRouter.homeOwnerChatThreads);
      return;
    }
    await AppRouter.push(
      context,
      AppRouter.homeOwnerBidVendorChat,
      arguments: {
        'bidProjectId': bidProjectId,
        'vendorId': vendorId,
        'peerTitle': payload.peerTitle,
      },
    );
    return;
  }

  if (action == HomeownerNotificationAction.supportChat) {
    await AppRouter.push(
      context,
      AppRouter.homeOwnerLiveChat,
      arguments: const {'mode': 'support'},
    );
    return;
  }

  if (action == HomeownerNotificationAction.storyReply ||
      action == HomeownerNotificationAction.storyReaction) {
    // Deferred for future release: homeowner story deep-link launch is disabled
    // while story UI/package wiring stays out of the app build.
    // PendingStoryLaunch.schedule(
    //   storyId: payload.storyId,
    //   ownerId: payload.ownerId,
    // );
    await AppRouter.push(context, AppRouter.homeOwnerInterface);
    return;
  }

  final isEstimateSaved =
      action == HomeownerNotificationAction.estimateSaved ||
      titleLower.contains('estimate saved');
  if (isEstimateSaved) {
    final highlightId = await resolveEstimateSavedHighlightId(userId, data);
    if (!context.mounted) return;
    final args = <String, dynamic>{};
    if (highlightId != null && highlightId.isNotEmpty) {
      args[kHomeownerEstimateHighlightIdArg] = highlightId;
    }
    await AppRouter.push(
      context,
      AppRouter.homeOwnerEstimates,
      arguments: args.isEmpty ? null : args,
    );
    return;
  }

  if (context.mounted) {
    await AppRouter.push(context, AppRouter.homeOwnerInterface);
  }
}

String? _extractQuotedEstimateTitle(String message) {
  var match = RegExp(r'Your estimate "([^"]+)"').firstMatch(message);
  if (match != null) return match.group(1);
  match = RegExp(r"Your estimate '([^']+)'").firstMatch(message);
  return match?.group(1);
}
