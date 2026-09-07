import '../widgets/architect_description_ai_button.dart';
import '../widgets/architect_saved_dialog.dart';
import '../widgets/architect_description_editor.dart';
import 'package:flutter/material.dart';
import 'package:app/shared/widgets/firestore_image.dart';
import 'package:app/features/shell/presentation/widgets/fabricator_bottom_nav.dart';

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
import 'architect_design_preview_page.dart';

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
  String _search = '';
  late final ProjectUploadCubit _uploads;

  @override
  void initState() {
    super.initState();
    _store = widget.workspace ?? ArchitectWorkspaceStore.instance;
    _uploads = ProjectUploadCubit(
      widget.uploadActions ??
          ProjectUploadUseCases(ProjectUploadRepository.instance),
    );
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
              padding: const EdgeInsets.fromLTRB(
                20,
                18,
                20,
                FabricatorBottomNav.height + 40,
              ),
              children: [
                _ProjectsHeader(onAdd: _addProject),
                ProjectUploadPanel(cubit: _uploads),
                const SizedBox(height: 18),
                ArchitectWorkspaceSearch(
                  hint: 'Search projects...',
                  onChanged: (value) =>
                      setState(() => _search = value.trim().toLowerCase()),
                ),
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
                      onTap: () => _previewProject(project),
                      onEdit: () => _editProject(originalIndex),
                      onDelete: () => _deleteProject(originalIndex),
                    ),
                  );
                }),
                if (_store.isLoading) const LinearProgressIndicator(),
                if (_store.syncError != null) ...[
                  Text(_store.syncError!),
                  WorkspaceRecoveryPanel(repository: _store),
                ] else if (_store.pendingChanges)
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
    final selectedStatus = ['Active', 'Pending', 'Closed'][_selectedTab];
    return _store.projects
        .where(
          (project) =>
              architectProjectStatus(project.status) == selectedStatus &&
              '${project.title} ${project.client} ${project.description}'
                  .toLowerCase()
                  .contains(_search),
        )
        .toList(growable: false);
  }

  void _previewProject(ArchitectProjectItem project) {
    Navigator.of(context, rootNavigator: true).push<void>(
      MaterialPageRoute(
        builder: (_) => ArchitectDesignPreviewPage(
          title: project.title,
          description: project.description,
          descriptionHtml: project.descriptionHtml,
          imageUrls: project.assetUrls,
          status: architectProjectStatus(project.status),
          backLabel: 'Back to My Projects',
        ),
      ),
    );
  }

  Future<void> _addProject() async {
    final sessionKey = _uploads.captureSession();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      backgroundColor: Colors.transparent,
      builder: (_) => _ProjectEditorSheet(
        onSave: (result) => _queueProject(
          ProjectUploadDraft(
            sessionKey: sessionKey,
            operationId: result.operationId,
            project: {
              'id': '',
              'title': result.title,
              'client': result.client,
              'description': result.description,
              'descriptionHtml': result.descriptionHtml,
              'status': result.status,
              'assetUrls': <String>[],
            },
            assetPaths: result.assets.map((asset) => asset.path).toList(),
          ),
          result.status,
        ),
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
        onSave: (result) => _queueProject(
          ProjectUploadDraft(
            sessionKey: sessionKey,
            operationId: result.operationId,
            baseProject: Map<String, dynamic>.from(project.toJson()),
            project: {
              ...project.toJson(),
              'title': result.title,
              'client': result.client,
              'description': result.description,
              'descriptionHtml': result.descriptionHtml,
              'status': result.status,
            },
            assetPaths: result.assets.map((asset) => asset.path).toList(),
          ),
          result.status,
        ),
      ),
    );
  }

  Future<void> _queueProject(ProjectUploadDraft draft, String status) async {
    await _uploads.queue(draft);
    if (mounted) setState(() => _selectedTab = status == 'Pending' ? 1 : 0);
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
    required this.descriptionHtml,
    required this.assets,
    required this.status,
  });

  final String title;
  final String operationId;
  final String client;
  final String description;
  final String descriptionHtml;
  final List<XFile> assets;
  final String status;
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
  late final RichDescriptionController _description;
  List<XFile> _assets = const [];
  String? _error;
  String? _status;
  bool _saving = false;
  final _operationId = newProjectUploadId();

  bool get _editing => widget.project != null;

  @override
  void initState() {
    super.initState();
    final initialStatus = widget.project == null
        ? null
        : architectProjectStatus(widget.project!.status);
    _status = initialStatus == 'Closed' ? null : initialStatus;
    _title = TextEditingController(text: widget.project?.title ?? '');
    _client = TextEditingController(text: widget.project?.client ?? '');
    _description = RichDescriptionController(
      html: widget.project?.descriptionHtml ?? '',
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
    if (_status == null) {
      setState(() => _error = 'Choose Active or Pending before saving.');
      return;
    }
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
          descriptionHtml: _description.html,
          assets: _assets,
          status: _status!,
        ),
      );
      if (!mounted) return;
      await showArchitectSavedDialog(
        context,
        editing: widget.project != null,
        project: true,
      );
      if (mounted) Navigator.pop(context);
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = error is StateError
              ? error.message.toString()
              : 'Could not save the upload on this device. Check that the selected images are available and retry.',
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
                        const Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Project status *',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        RadioGroup<String>(
                          groupValue: _status,
                          onChanged: (value) => setState(() => _status = value),
                          child: Row(
                            children: [
                              for (final status in ['Active', 'Pending'])
                                Expanded(
                                  child: Material(
                                    color: Colors.transparent,
                                    child: RadioListTile<String>(
                                      value: status,
                                      contentPadding: EdgeInsets.zero,
                                      title: Text(status),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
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
                        ArchitectDescriptionEditor(
                          action: ArchitectDescriptionAiButton(
                            controller: _description,
                            enabled: !_saving,
                            pictures: () => [
                              ..._assets.map((p) => p.path),
                              ...?widget.project?.assetUrls,
                            ],
                            contextText: () => _title.text,
                          ),
                          controller: _description,
                          label: 'Description',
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
          for (final item in [(0, 'Active'), (1, 'Pending'), (2, 'Closed')])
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

class _ProjectVisualCard extends StatelessWidget {
  const _ProjectVisualCard({
    required this.project,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });
  final ArchitectProjectItem project;
  final VoidCallback onTap, onEdit, onDelete;

  @override
  Widget build(BuildContext context) {
    const green = Color(0xFF4F9672);
    const placeholder = ColoredBox(
      color: Color(0xFFEAF4EF),
      child: Center(
        child: Icon(Icons.architecture_rounded, color: green, size: 48),
      ),
    );
    return Material(
      color: AppColors.surfaceFor(context),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: const BorderSide(color: green, width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onDoubleTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 188,
              child: project.assetUrls.isEmpty
                  ? placeholder
                  : FirestoreImage(
                      uri: project.assetUrls.first,
                      fit: BoxFit.cover,
                      placeholder: placeholder,
                    ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 4, 4),
              child: Row(
                children: [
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
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          [
                            architectProjectStatus(project.status),
                            if (project.client.trim().isNotEmpty)
                              project.client.trim(),
                          ].join(' · '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: AppColors.mutedFor(context),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  TextButton.icon(
                    onPressed: onEdit,
                    style: TextButton.styleFrom(
                      foregroundColor: green,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                    ),
                    icon: const Icon(Icons.edit_outlined, size: 16),
                    label: const Text('Edit'),
                  ),
                  PopupMenuButton<String>(
                    tooltip: 'Project options',
                    icon: const Icon(Icons.more_vert_rounded, color: green),
                    position: PopupMenuPosition.under,
                    color: AppColors.surfaceFor(context),
                    surfaceTintColor: Colors.transparent,
                    elevation: 6,
                    shadowColor: Colors.black.withValues(alpha: .18),
                    constraints: const BoxConstraints(minWidth: 210),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                      side: BorderSide(color: AppColors.borderFor(context)),
                    ),
                    onSelected: (value) {
                      if (value == 'edit') onEdit();
                      if (value == 'delete') onDelete();
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                        value: 'edit',
                        height: 56,
                        child: Row(
                          children: [
                            Icon(Icons.edit_outlined, color: green, size: 21),
                            SizedBox(width: 12),
                            Text(
                              'Edit project',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                      PopupMenuDivider(height: 1),
                      PopupMenuItem(
                        value: 'delete',
                        height: 56,
                        child: Row(
                          children: [
                            Icon(
                              Icons.delete_outline_rounded,
                              color: Color(0xFFC14D4D),
                              size: 21,
                            ),
                            SizedBox(width: 12),
                            Text(
                              'Delete project',
                              style: TextStyle(
                                color: Color(0xFFC14D4D),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 8, 14, 14),
              child: Text(
                'Double-tap to preview',
                style: TextStyle(
                  color: AppColors.mutedFor(context),
                  fontSize: 11,
                ),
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
