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
  if (project.projectId.trim().isEmpty) {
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

  context.pushNamed(
    AppRouter.fabricatorBidChat,
    extra: BidChatRoutePayload(
      bidProjectId: project.projectId,
      vendorId: currentUserId.trim(),
      peerTitle: peerTitle,
    ),
  );
}
