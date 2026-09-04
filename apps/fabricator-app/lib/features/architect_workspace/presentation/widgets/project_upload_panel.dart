import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../cubit/project_upload_cubit.dart';

class ProjectUploadPanel extends StatelessWidget {
  const ProjectUploadPanel({super.key, required this.cubit});
  final ProjectUploadCubit cubit;

  @override
  Widget build(
    BuildContext context,
  ) => BlocBuilder<ProjectUploadCubit, ProjectUploadState>(
    bloc: cubit,
    builder: (context, state) => Column(
      children: [
        if (state.error != null) Text(state.error!),
        for (final upload in state.pending)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(
              upload.status == 'failed'
                  ? Icons.error_outline
                  : Icons.cloud_upload_outlined,
            ),
            title: Text(upload.title),
            subtitle: Text(
              upload.error == 'ProjectUploadConflict'
                  ? 'Cloud conflict. Kept on this device; discard to edit the cloud version.'
                  : upload.status == 'syncing'
                  ? 'Uploading'
                  : upload.status == 'failed'
                  ? 'Upload needs attention. Retry or discard.'
                  : 'Upload queued on this device',
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'Retry upload',
                  icon: const Icon(Icons.refresh),
                  onPressed: upload.status == 'syncing'
                      ? null
                      : () => cubit.retry(upload.id),
                ),
                IconButton(
                  tooltip: 'Discard upload',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: upload.status == 'syncing'
                      ? null
                      : () async {
                          final discard = await showDialog<bool>(
                            context: context,
                            builder: (context) => AlertDialog(
                              title: const Text('Discard pending upload?'),
                              content: const Text(
                                'The saved upload and its staged files will be removed from this device. Cloud projects will not be changed.',
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () =>
                                      Navigator.pop(context, false),
                                  child: const Text('Cancel'),
                                ),
                                TextButton(
                                  onPressed: () => Navigator.pop(context, true),
                                  child: const Text('Discard'),
                                ),
                              ],
                            ),
                          );
                          if (discard == true) await cubit.discard(upload.id);
                        },
                ),
              ],
            ),
          ),
      ],
    ),
  );
}
