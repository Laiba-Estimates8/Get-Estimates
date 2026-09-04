import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../application/workspace_recovery_usecases.dart';
import '../../domain/workspace_recovery.dart';
import '../cubit/workspace_recovery_cubit.dart';

class WorkspaceRecoveryPanel extends StatefulWidget {
  const WorkspaceRecoveryPanel({required this.repository, super.key});
  final WorkspaceRecoveryRepository repository;
  @override
  State<WorkspaceRecoveryPanel> createState() => _WorkspaceRecoveryPanelState();
}

class _WorkspaceRecoveryPanelState extends State<WorkspaceRecoveryPanel> {
  late final WorkspaceRecoveryCubit _cubit = WorkspaceRecoveryCubit(
    InspectWorkspaceConflict(widget.repository),
    ResolveWorkspaceConflict(widget.repository),
  );
  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }

  Future<void> _review() async {
    await _cubit.review();
    if (!mounted) return;
    final summary = _cubit.state.summary;
    if (summary == null) return;
    final choice = await showDialog<WorkspaceConflictChoice>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Choose a workspace version'),
        content: Text(
          'This device: ${summary.deviceProjects} projects.\n'
          'Cloud: ${summary.cloudProjects} projects.\n\n'
          'Your choice replaces the other workspace version, including profile, rates and portfolio edits. '
          'The current device version is backed up locally before replacement.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () =>
                Navigator.pop(context, WorkspaceConflictChoice.useCloud),
            child: const Text('Use cloud version'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(context, WorkspaceConflictChoice.keepDevice),
            child: const Text('Keep this device'),
          ),
        ],
      ),
    );
    if (choice != null && mounted) await _cubit.choose(choice);
  }

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<WorkspaceRecoveryCubit, WorkspaceRecoveryState>(
        bloc: _cubit,
        builder: (context, state) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextButton.icon(
              onPressed: state.busy ? null : _review,
              icon: const Icon(Icons.compare_arrows_rounded),
              label: Text(
                state.busy ? 'Checking versions...' : 'Resolve sync conflict',
              ),
            ),
            if (state.error != null)
              Text(
                state.error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
          ],
        ),
      );
}
