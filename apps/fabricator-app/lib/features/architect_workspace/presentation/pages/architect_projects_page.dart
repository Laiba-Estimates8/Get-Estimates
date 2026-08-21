import 'package:flutter/material.dart';

import 'package:app/features/architect_workspace/data/architect_workspace_store.dart';
import 'package:app/features/architect_workspace/presentation/pages/architect_motion.dart';
import 'package:app/features/architect_workspace/presentation/pages/architect_action_sheets.dart';

class ArchitectProjectsPage extends StatefulWidget {
  const ArchitectProjectsPage({super.key});

  @override
  State<ArchitectProjectsPage> createState() => _ArchitectProjectsPageState();
}

class _ArchitectProjectsPageState extends State<ArchitectProjectsPage> {
  final _store = ArchitectWorkspaceStore.instance;

  @override
  void initState() {
    super.initState();
    _store.load();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _store,
      builder: (context, _) => SafeArea(
        child: ArchitectReveal(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
            children: [
              const Text(
                'My projects',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF16222A),
                ),
              ),
              const SizedBox(height: 5),
              const Text(
                'Manage active, planning, and completed work separately.',
                style: TextStyle(color: Color(0xFF5F7380)),
              ),
              const SizedBox(height: 20),
              Card(
                color: const Color(0xFF3F7F62),
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.architecture,
                        color: Colors.white,
                        size: 30,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${_store.projects.length} active workspace projects',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Projects here remain independent from portfolio showcase imports.',
                              style: TextStyle(
                                color: Color(0xFFEAF4EF),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              if (_store.projects.isEmpty) const _ProjectEmptyState(),
              ..._store.projects.asMap().entries.map((entry) {
                final index = entry.key;
                final project = entry.value;
                return Card(
                  child: ListTile(
                    onTap: () => _editProject(index),
                    leading: const CircleAvatar(
                      backgroundColor: Color(0xFFEAF4EF),
                      child: Icon(
                        Icons.folder_outlined,
                        color: Color(0xFF4F9672),
                      ),
                    ),
                    title: Text(
                      project.title,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      [
                        project.client,
                        project.description,
                        if (project.assetUrls.isNotEmpty)
                          project.assetUrls.length.toString() +
                              ' visual assets',
                      ].where((value) => value.trim().isNotEmpty).join(' · '),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Color(0xFF5F7380)),
                    ),
                    trailing: PopupMenuButton<String>(
                      onSelected: (value) {
                        if (value == 'edit') _editProject(index);
                        if (value == 'delete') _deleteProject(index);
                      },
                      itemBuilder: (context) => const [
                        PopupMenuItem(
                          value: 'edit',
                          child: Text('Edit project'),
                        ),
                        PopupMenuItem(
                          value: 'delete',
                          child: Text('Delete project'),
                        ),
                      ],
                    ),
                  ),
                );
              }),
              const SizedBox(height: 18),
              OutlinedButton.icon(
                onPressed: () => _store.syncNow(),
                icon: const Icon(Icons.sync),
                label: const Text('Sync projects'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _editProject(int index) async {
    final project = _store.projects[index];
    final title = TextEditingController(text: project.title);
    final client = TextEditingController(text: project.client);
    final description = TextEditingController(text: project.description);
    final result = await showModalBottomSheet<ArchitectProjectItem>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          12,
          20,
          MediaQuery.viewInsetsOf(sheetContext).bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Edit project',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 18),
            TextField(
              controller: title,
              decoration: const InputDecoration(
                labelText: 'Project title',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: client,
              decoration: const InputDecoration(
                labelText: 'Client, area, or location',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: description,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Project description',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.pop(
                  sheetContext,
                  ArchitectProjectItem(
                    title: title.text.trim(),
                    client: client.text.trim(),
                    description: description.text.trim(),
                    status: project.status,
                    assetUrls: project.assetUrls,
                  ),
                ),
                child: const Text('Save project changes'),
              ),
            ),
          ],
        ),
      ),
    );
    title.dispose();
    client.dispose();
    description.dispose();
    if (result == null || result.title.isEmpty || result.description.isEmpty)
      return;
    await _store.updateProject(index, result);
  }

  Future<void> _deleteProject(int index) async {
    final shouldDelete = await showArchitectDeleteSheet(
      context,
      title: 'Delete this project?',
      message:
          'The project and its presentation entry will be removed from your architect workspace.',
    );
    if (shouldDelete) await _store.deleteProject(index);
  }
}

class _ProjectEmptyState extends StatelessWidget {
  const _ProjectEmptyState();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(24),
    decoration: BoxDecoration(
      color: const Color(0xFFF8FAF9),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: const Color(0xFFDCE7EE)),
    ),
    child: const Column(
      children: [
        Icon(Icons.folder_open_outlined, size: 42, color: Color(0xFF4F9672)),
        SizedBox(height: 10),
        Text(
          'No projects yet',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: Color(0xFF16222A),
          ),
        ),
        SizedBox(height: 5),
        Text(
          'Add projects from your Architect Profile. They will appear here automatically.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Color(0xFF5F7380), fontSize: 12),
        ),
      ],
    ),
  );
}
