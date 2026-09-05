import 'package:flutter/material.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/shared/widgets/firestore_image.dart';
import '../../data/architect_workspace_store.dart';

/// Workspace uploads append new projects; edits retain their original position.
List<ArchitectProjectItem> latestDesignerProjects(
  List<ArchitectProjectItem> projects,
) => projects.reversed.take(2).toList(growable: false);

class ArchitectRecentProjects extends StatelessWidget {
  const ArchitectRecentProjects({
    super.key,
    required this.projects,
    required this.onOpen,
    this.loading = false,
  });
  final List<ArchitectProjectItem> projects;
  final VoidCallback onOpen;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final recent = latestDesignerProjects(projects);
    const green = Color(0xFF4F9672);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Projects',
                style: TextStyle(
                  color: AppColors.textFor(context),
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (recent.isNotEmpty)
              Text(
                'Latest ${recent.length}',
                style: TextStyle(
                  color: AppColors.mutedFor(context),
                  fontSize: 11,
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (recent.isEmpty && !loading)
          Material(
            color: AppColors.surfaceFor(context),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: BorderSide(color: AppColors.borderFor(context)),
            ),
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              leading: const Icon(Icons.add_circle_outline, color: green),
              title: Text(
                'No projects yet. Add your first project.',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.mutedFor(context),
                ),
              ),
              onTap: onOpen,
            ),
          ),
        for (final project in recent) ...[
          Material(
            color: AppColors.surfaceFor(context),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: const BorderSide(color: green, width: 1),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onOpen,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: SizedBox(
                        width: 72,
                        height: 72,
                        child: project.assetUrls.isEmpty
                            ? const ColoredBox(
                                color: Color(0xFFEAF4EF),
                                child: Icon(
                                  Icons.architecture_rounded,
                                  color: green,
                                ),
                              )
                            : FirestoreImage(
                                uri: project.assetUrls.first,
                                fit: BoxFit.cover,
                                placeholder: const ColoredBox(
                                  color: Color(0xFFEAF4EF),
                                  child: Icon(
                                    Icons.architecture_rounded,
                                    color: green,
                                  ),
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            project.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: AppColors.textFor(context),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            project.description,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: AppColors.mutedFor(context),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded, color: green),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}
