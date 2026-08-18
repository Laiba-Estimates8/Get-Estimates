import 'package:flutter/material.dart';

import 'package:app/features/architect_workspace/data/architect_workspace_store.dart';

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
            for (final project in _store.projects)
              Card(
                child: ListTile(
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
                    project.client,
                    style: const TextStyle(color: Color(0xFF5F7380)),
                  ),
                  trailing: Text(
                    project.status,
                    style: const TextStyle(
                      color: Color(0xFF4F9672),
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 18),
            OutlinedButton.icon(
              onPressed: () => _store.syncNow(),
              icon: const Icon(Icons.sync),
              label: const Text('Sync projects'),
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
