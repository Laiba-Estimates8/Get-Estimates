import 'package:flutter/material.dart';

import 'package:app/core/theme/app_colors.dart';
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
  int _selectedTab = 0;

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
              _ProjectsHeader(onAdd: _addProject),
              const SizedBox(height: 18),
              const ArchitectWorkspaceSearch(hint: 'Search projects...'),
              const SizedBox(height: 18),
              _ProjectStatusTabs(
                selected: _selectedTab,
                onChanged: (value) => setState(() => _selectedTab = value),
              ),
              const SizedBox(height: 18),
              ..._filteredProjects.asMap().entries.map((entry) {
                final project = entry.value;
                final originalIndex = _store.projects.indexOf(project);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: _ProjectVisualCard(
                    project: project,
                    onTap: () => _editProject(originalIndex),
                    onEdit: () => _editProject(originalIndex),
                    onDelete: () => _deleteProject(originalIndex),
                  ),
                );
              }),
              if (_filteredProjects.isEmpty) const _ProjectEmptyState(),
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

  List<ArchitectProjectItem> get _filteredProjects {
    final closed = {'completed', 'closed', 'archived'};
    return _store.projects
        .where(
          (project) => _selectedTab == 1
              ? closed.contains(project.status.toLowerCase())
              : !closed.contains(project.status.toLowerCase()),
        )
        .toList(growable: false);
  }

  Future<void> _addProject() async {
    final title = TextEditingController();
    final client = TextEditingController();
    final description = TextEditingController();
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
              'Add project',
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
              child: FilledButton.icon(
                onPressed: () => Navigator.pop(
                  sheetContext,
                  ArchitectProjectItem(
                    title: title.text.trim(),
                    client: client.text.trim(),
                    description: description.text.trim(),
                    status: 'Planning',
                  ),
                ),
                icon: const Icon(Icons.add_rounded),
                label: const Text('Add project'),
              ),
            ),
          ],
        ),
      ),
    );
    title.dispose();
    client.dispose();
    description.dispose();
    if (result == null || result.title.isEmpty || result.description.isEmpty) {
      return;
    }
    await _store.saveProject(result);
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
    if (result == null || result.title.isEmpty || result.description.isEmpty) {
      return;
    }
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

class _ProjectsHeader extends StatelessWidget {
  const _ProjectsHeader({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(
          child: Text(
            'My Projects',
            style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900),
          ),
        ),
        IconButton.filled(
          tooltip: 'Add project',
          onPressed: onAdd,
          icon: const Icon(Icons.add_rounded),
          style: IconButton.styleFrom(
            backgroundColor: AppColors.primaryGrStart,
            foregroundColor: Colors.white,
            fixedSize: const Size(48, 48),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
            ),
          ),
        ),
      ],
    );
  }
}

class _ProjectStatusTabs extends StatelessWidget {
  const _ProjectStatusTabs({required this.selected, required this.onChanged});

  final int selected;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFE7EFEB),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          for (final item in [(0, 'Active projects'), (1, 'Closed projects')])
            Expanded(
              child: GestureDetector(
                onTap: () => onChanged(item.$1),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  decoration: BoxDecoration(
                    color: selected == item.$1
                        ? const Color(0xFF4F9672)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    item.$2,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: selected == item.$1
                          ? Colors.white
                          : const Color(0xFF5F7380),
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ProjectVisualCard extends StatefulWidget {
  const _ProjectVisualCard({
    required this.project,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  final ArchitectProjectItem project;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  State<_ProjectVisualCard> createState() => _ProjectVisualCardState();
}

class _ProjectVisualCardState extends State<_ProjectVisualCard> {
  final _controller = PageController();
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final assets = widget.project.assetUrls;
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: InkWell(
        onTap: widget.onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 188,
              child: assets.isEmpty
                  ? const ColoredBox(
                      color: Color(0xFFEAF4EF),
                      child: Center(
                        child: Icon(
                          Icons.architecture_rounded,
                          color: Color(0xFF4F9672),
                          size: 48,
                        ),
                      ),
                    )
                  : Stack(
                      children: [
                        PageView.builder(
                          controller: _controller,
                          itemCount: assets.length,
                          onPageChanged: (value) =>
                              setState(() => _page = value),
                          itemBuilder: (context, index) => Image.network(
                            assets[index],
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) =>
                                const ColoredBox(
                                  color: Color(0xFFEAF4EF),
                                  child: Icon(
                                    Icons.broken_image_outlined,
                                    color: Color(0xFF4F9672),
                                  ),
                                ),
                          ),
                        ),
                        if (assets.length > 1)
                          Positioned(
                            bottom: 12,
                            left: 0,
                            right: 0,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                for (
                                  var index = 0;
                                  index < assets.length;
                                  index++
                                )
                                  AnimatedContainer(
                                    duration: const Duration(milliseconds: 180),
                                    margin: const EdgeInsets.symmetric(
                                      horizontal: 3,
                                    ),
                                    width: _page == index ? 18 : 7,
                                    height: 7,
                                    decoration: BoxDecoration(
                                      color: _page == index
                                          ? Colors.white
                                          : Colors.white54,
                                      borderRadius: BorderRadius.circular(99),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                      ],
                    ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(15, 13, 8, 14),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.project.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFF16222A),
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${widget.project.status} · ${widget.project.client}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFF5F7380),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'edit') widget.onEdit();
                      if (value == 'delete') widget.onDelete();
                    },
                    itemBuilder: (context) => const [
                      PopupMenuItem(value: 'edit', child: Text('Edit project')),
                      PopupMenuItem(
                        value: 'delete',
                        child: Text('Delete project'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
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
