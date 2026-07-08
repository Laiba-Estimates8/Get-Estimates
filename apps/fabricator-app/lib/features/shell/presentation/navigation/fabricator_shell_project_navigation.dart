import 'package:app/core/logging/fabricator_logger.dart';
import 'package:app/core/router/app_router.dart';
import 'package:app/core/router/route_payloads.dart';
import 'package:app/features/shell/domain/entities/fabricator_shell_project.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

void openFabricatorShellProjectChat(
  BuildContext context, {
  required FabricatorShellProject project,
  required String currentUserId,
}) {
  final traceId = FabricatorLogger.traceId('shell-chat');
  FabricatorLogger.activateTrace(traceId);
  if (project.projectId.trim().isEmpty) {
    FabricatorLogger.warning('ui_action_blocked', <String, Object?>{
      'traceId': traceId,
      'action': 'shell_project_chat_open',
      'feature': 'shell_projects',
      'reason': 'missingProjectId',
      'projectSource': project.source.name,
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Project is not available for chat yet.')),
    );
    return;
  }

  final peerTitle =
      (project.customerName != null && project.customerName!.trim().isNotEmpty)
      ? project.customerName!.trim()
      : project.title.trim().isNotEmpty
      ? project.title.trim()
      : 'Chat';

  FabricatorLogger.uiAction('shell_project_chat_open', <String, Object?>{
    'traceId': traceId,
    'feature': 'shell_projects',
    'projectId': project.projectId,
    'projectSource': project.source.name,
    'hasVendorId': currentUserId.trim().isNotEmpty,
  });
  context.pushNamed(
    AppRouter.fabricatorBidChat,
    extra: BidChatRoutePayload(
      bidProjectId: project.projectId,
      vendorId: currentUserId.trim(),
      peerTitle: peerTitle,
      traceId: traceId,
    ),
  );
}
