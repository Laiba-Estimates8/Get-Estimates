import 'package:flutter/material.dart';
import 'package:app/shared/widgets/firestore_image.dart';

import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/architect_workspace/data/architect_workspace_store.dart';
import 'package:app/features/architect_workspace/presentation/pages/architect_motion.dart';
import 'package:app/features/architect_workspace/presentation/pages/architect_action_sheets.dart';
import 'package:app/features/architect_workspace/presentation/widgets/architect_form_widgets.dart';
import 'package:image_picker/image_picker.dart';
import '../widgets/workspace_recovery_panel.dart';
import '../../data/project_upload_repository.dart';
import '../../application/project_upload_use_cases.dart';
import '../../domain/project_uploads.dart';
import '../cubit/project_upload_cubit.dart';
import '../widgets/project_upload_panel.dart';

class ArchitectProjectsPage extends StatefulWidget {
  const ArchitectProjectsPage({super.key, this.workspace, this.uploadActions});

  final ArchitectWorkspaceStore? workspace;
  final ProjectUploadUseCases? uploadActions;

  @override
  State<ArchitectProjectsPage> createState() => _ArchitectProjectsPageState();
}

class _ArchitectProjectsPageState extends State<ArchitectProjectsPage> {
  late final ArchitectWorkspaceStore _store;
  int _selectedTab = 0;
  late final ProjectUploadCubit _uploads;

  @override
  void initState() {
    super.initState();
    _store = widget.workspace ?? ArchitectWorkspaceStore.instance;
    _uploads = ProjectUploadCubit(widget.uploadActions ?? ProjectUploadUseCases(ProjectUploadRepository.instance));
    _store.load();
  }

  @override
  void dispose() {
    _uploads.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _store,
      builder: (context, _) => SafeArea(
        child: ArchitectReveal(
          child: RefreshIndicator(
            onRefresh: _store.syncNow,
            color: AppColors.primaryGrStart,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
              children: [
                _ProjectsHeader(onAdd: _addProject),
                ProjectUploadPanel(cubit: _uploads),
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
                if (_store.isLoading) const LinearProgressIndicator(),
                if (_store.syncError != null)
                  ...[
                    Text(_store.syncError!),
                    WorkspaceRecoveryPanel(repository: _store),
                  ]
                else if (_store.pendingChanges)
                  const Text('Pending sync')
                else if (!_store.isLoading && _filteredProjects.isEmpty)
                  const _ProjectEmptyState(),
              ],
            ),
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
    final sessionKey = _uploads.captureSession();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      backgroundColor: Colors.transparent,
      builder: (_) => _ProjectEditorSheet(
        onSave: (result) => _uploads.queue(ProjectUploadDraft(
          sessionKey: sessionKey,
          operationId: result.operationId,
          project: {'id': '', 'title': result.title, 'client': result.client,
            'description': result.description, 'status': 'Planning', 'assetUrls': <String>[]},
          assetPaths: result.assets.map((asset) => asset.path).toList(),
        )),
      ),
    );
  }

  Future<void> _editProject(int index) async {
    if (index < 0 || index >= _store.projects.length) {
      _message('This project is no longer available.');
      return;
    }
    final project = _store.projects[index];
    final sessionKey = _uploads.captureSession();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      backgroundColor: Colors.transparent,
      builder: (_) => _ProjectEditorSheet(
        project: project,
        onSave: (result) => _uploads.queue(ProjectUploadDraft(
          sessionKey: sessionKey,
          operationId: result.operationId,
          baseProject: Map<String, dynamic>.from(project.toJson()),
          project: {...project.toJson(), 'title': result.title,
            'client': result.client, 'description': result.description},
          assetPaths: result.assets.map((asset) => asset.path).toList(),
        )),
      ),
    );
  }

  void _message(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _deleteProject(int index) async {
    final shouldDelete = await showArchitectDeleteSheet(
      context,
      title: 'Delete this project?',
      message:
          'The project and its presentation entry will be removed from your designer workspace.',
    );
    if (shouldDelete) await _store.deleteProject(index);
  }
}

class _ProjectEditorResult {
  const _ProjectEditorResult({
    required this.operationId,
    required this.title,
    required this.client,
    required this.description,
    required this.assets,
  });

  final String title;
  final String operationId;
  final String client;
  final String description;
  final List<XFile> assets;
}

class _ProjectEditorSheet extends StatefulWidget {
  const _ProjectEditorSheet({this.project, required this.onSave});

  final ArchitectProjectItem? project;
  final Future<void> Function(_ProjectEditorResult) onSave;

  @override
  State<_ProjectEditorSheet> createState() => _ProjectEditorSheetState();
}

class _ProjectEditorSheetState extends State<_ProjectEditorSheet> {
  final _picker = ImagePicker();
  late final TextEditingController _title;
  late final TextEditingController _client;
  late final TextEditingController _description;
  List<XFile> _assets = const [];
  String? _error;
  bool _saving = false;
  final _operationId = newProjectUploadId();

  bool get _editing => widget.project != null;

  @override
  void initState() {
    super.initState();
    _title = TextEditingController(text: widget.project?.title ?? '');
    _client = TextEditingController(text: widget.project?.client ?? '');
    _description = TextEditingController(
      text: widget.project?.description ?? '',
    );
  }

  @override
  void dispose() {
    _title.dispose();
    _client.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _pickAssets() async {
    try {
      final selected = await _picker.pickMultiImage(
        maxWidth: 1920,
        maxHeight: 1920,
        imageQuality: 82,
      );
      if (!mounted || selected.isEmpty) return;
      final existingCount = widget.project?.assetUrls.length ?? 0;
      final remaining = (8 - existingCount).clamp(0, 8).toInt();
      setState(() {
        _assets = selected.take(remaining).toList(growable: false);
        _error = null;
      });
    } catch (error) {
      if (mounted) setState(() => _error = 'Could not select visuals: $error');
    }
  }

  Future<void> _submit() async {
    if (_saving) return;
    final title = _title.text.trim();
    final description = _description.text.trim();
    final existingCount = widget.project?.assetUrls.length ?? 0;
    if (title.isEmpty || description.isEmpty) {
      setState(() => _error = 'Add a project title and description.');
      return;
    }
    if (existingCount == 0 && _assets.isEmpty) {
      setState(() => _error = 'Add at least one project visual.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.onSave(
        _ProjectEditorResult(
          operationId: _operationId,
          title: title,
          client: _client.text.trim(),
          description: description,
          assets: _assets,
        ),
      );
      if (mounted) Navigator.pop(context);
    } catch (error) {
      if (mounted) {
        setState(
          () => _error =
              error is StateError ? error.message.toString() :
              'Could not save the upload on this device. Check that the selected images are available and retry.',
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final savedVisualCount = widget.project?.assetUrls.length ?? 0;
    final remainingVisualCount = (8 - savedVisualCount).clamp(0, 8).toInt();
    return PopScope(
      canPop: !_saving,
      child: AbsorbPointer(
        absorbing: _saving,
        child: Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * .9,
          ),
          decoration: BoxDecoration(
            color: AppColors.pageBackground(context),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
          ),
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsets.fromLTRB(
                20,
                12,
                20,
                MediaQuery.viewInsetsOf(context).bottom + 24,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 42,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.borderFor(context),
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    _editing ? 'Edit project' : 'Add project',
                    style: TextStyle(
                      color: AppColors.textFor(context),
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Add project details and visuals for your profile.',
                    style: TextStyle(color: AppColors.mutedFor(context)),
                  ),
                  const SizedBox(height: 18),
                  ArchitectFormSection(
                    title: 'Project visuals',
                    subtitle: savedVisualCount > 0
                        ? '$savedVisualCount saved · add up to $remainingVisualCount more'
                        : 'Add up to 8 images. The first image is the cover.',
                    child: Column(
                      children: [
                        ArchitectMediaPicker(
                          count: _assets.length,
                          onTap: _pickAssets,
                          enabled: remainingVisualCount > 0,
                          title: _assets.isEmpty
                              ? 'Choose images'
                              : 'Change images',
                        ),
                        if (_assets.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          ArchitectSelectedAssets(
                            files: _assets,
                            onRemove: (index) => setState(() {
                              final next = [..._assets]..removeAt(index);
                              _assets = next;
                            }),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  ArchitectFormSection(
                    title: 'Project details',
                    child: Column(
                      children: [
                        ArchitectFormField(
                          controller: _title,
                          label: 'Project title',
                          hint: 'Modern family residence',
                          textInputAction: TextInputAction.next,
                        ),
                        const SizedBox(height: 12),
                        ArchitectFormField(
                          controller: _client,
                          label: 'Client or location',
                          hint: 'DHA Lahore',
                          textInputAction: TextInputAction.next,
                        ),
                        const SizedBox(height: 12),
                        ArchitectFormField(
                          controller: _description,
                          label: 'Description',
                          hint:
                              'Briefly explain the project scope and outcome.',
                          maxLines: 4,
                        ),
                      ],
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      _error!,
                      style: const TextStyle(
                        color: Color(0xFFB5473C),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
                  ArchitectPrimaryButton(
                    label: _saving
                        ? 'Saving...'
                        : _editing
                        ? 'Save project'
                        : 'Add project',
                    icon: _editing ? Icons.check_rounded : Icons.add_rounded,
                    onPressed: _submit,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ProjectsHeader extends StatelessWidget {
  const _ProjectsHeader({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: Stack(
        alignment: Alignment.center,
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 58),
            child: Text(
              'My Projects',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.black,
                fontSize: 26,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: IconButton.filled(
              tooltip: 'Add project',
              onPressed: onAdd,
              icon: const Icon(Icons.add_rounded),
              style: IconButton.styleFrom(
                backgroundColor: AppColors.primaryGrStart,
                foregroundColor: Colors.white,
                fixedSize: const Size(48, 48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(36),
                ),
              ),
            ),
          ),
        ],
      ),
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
                          itemBuilder: (context, index) => FirestoreImage(
                            uri: assets[index],
                            fit: BoxFit.cover,
                            placeholder: const ColoredBox(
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
          'Add projects from your Designer Profile. They will appear here automatically.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Color(0xFF5F7380), fontSize: 12),
        ),
      ],
    ),
  );
}
