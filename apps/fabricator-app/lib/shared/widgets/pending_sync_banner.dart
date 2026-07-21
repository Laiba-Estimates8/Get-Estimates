import 'package:app/core/sync/fabricator_operation_outbox.dart';
import 'package:app/core/sync/pending_fabricator_operation.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:flutter/material.dart';

class PendingSyncBanner extends StatelessWidget {
  const PendingSyncBanner({required this.operationType, super.key});

  final String operationType;

  @override
  Widget build(BuildContext context) {
    final outbox = FabricatorOperationOutbox.instance;
    return ValueListenableBuilder<List<PendingFabricatorOperation>>(
      valueListenable: outbox.operations,
      builder: (context, operations, child) {
        final matching = operations
            .where((operation) => operation.type == operationType)
            .toList(growable: false);
        if (matching.isEmpty) return const SizedBox.shrink();
        final hasFailed = matching.any(
          (operation) =>
              operation.state == PendingFabricatorOperationState.failed,
        );
        return Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
          decoration: BoxDecoration(
            color: AppColors.elevatedSurfaceFor(context),
            border: Border.all(color: AppColors.borderFor(context)),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              Icon(
                hasFailed ? Icons.sync_problem_rounded : Icons.sync_rounded,
                color: hasFailed ? Colors.orange.shade700 : AppColors.success,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  hasFailed ? 'Sync failed' : 'Pending sync',
                  style: TextStyle(
                    color: AppColors.textFor(context),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Retry sync',
                onPressed: () => outbox.retryNow(operationType),
                icon: const Icon(Icons.refresh_rounded),
              ),
            ],
          ),
        );
      },
    );
  }
}
