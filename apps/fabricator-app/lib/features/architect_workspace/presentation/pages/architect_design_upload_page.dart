import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/architect_workspace/data/architect_workspace_store.dart';
import 'package:app/features/architect_workspace/presentation/pages/architect_motion.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';

class ArchitectDesignUploadPage extends StatefulWidget {
  const ArchitectDesignUploadPage({
    super.key,
    required this.onBack,
    required this.onUploaded,
  });

  final VoidCallback onBack;
  final VoidCallback onUploaded;

  @override
  State<ArchitectDesignUploadPage> createState() =>
      _ArchitectDesignUploadPageState();
}

class _ArchitectDesignUploadPageState extends State<ArchitectDesignUploadPage> {
  final _title = TextEditingController();
  final _tags = TextEditingController();
  final _features = TextEditingController();
  final _description = TextEditingController();
  final _store = ArchitectWorkspaceStore.instance;
  final _categories = const [
    'Residential architecture',
    'Interior design',
    'Commercial architecture',
    '3D visualization',
    'Floor plans & elevations',
    'Landscape design',
  ];
  List<XFile> _files = const [];
  String _category = 'Residential architecture';
  bool _saving = false;

  @override
  void dispose() {
    _title.dispose();
    _tags.dispose();
    _features.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _pickImages() async {
    try {
      final selected = await openFiles(
        acceptedTypeGroups: [
          XTypeGroup(
            label: 'Design images',
            extensions: ['jpg', 'jpeg', 'png', 'webp'],
            mimeTypes: ['image/jpeg', 'image/png', 'image/webp'],
          ),
        ],
      );
      if (!mounted || selected.isEmpty) return;
      setState(() => _files = selected.take(12).toList(growable: false));
    } catch (error) {
      if (!mounted) return;
      _message('Images could not be selected: $error');
    }
  }

  Future<void> _submit() async {
    final title = _title.text.trim();
    final description = _description.text.trim();
    if (_files.isEmpty || title.isEmpty || description.isEmpty) {
      _message('Add images, a title, and a complete description to continue.');
      return;
    }
    setState(() => _saving = true);
    try {
      await _store.saveDesignSet(
        files: _files,
        title: title,
        category: _category,
        description: description,
        tags: _tags.text.split(','),
        features: _features.text.split(','),
      );
      if (!mounted) return;
      _message('Design submitted for approval.');
      widget.onUploaded();
    } catch (error) {
      if (mounted) _message('Design upload failed: $error');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _message(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final muted = AppColors.mutedFor(context);
    return Scaffold(
      backgroundColor: AppColors.pageBackground(context),
      body: SafeArea(
        child: ArchitectReveal(
          child: ListView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(22, 22, 22, 44),
            children: [
              ArchitectPageHeader(
                title: 'Upload a design',
                subtitle: 'Build a complete story for every visual.',
                onBack: widget.onBack,
              ),
              const SizedBox(height: 22),
              _UploadHero(count: _files.length, onTap: _pickImages),
              if (_files.isNotEmpty) ...[
                const SizedBox(height: 12),
                SizedBox(
                  height: 94,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _files.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 9),
                    itemBuilder: (context, index) => _ImageThumb(
                      file: _files[index],
                      index: index,
                      onRemove: () => setState(() {
                        final next = [..._files]..removeAt(index);
                        _files = next;
                      }),
                    ),
                  ),
                ),
              ],
              Container(
                margin: const EdgeInsets.only(top: 24),
                padding: const EdgeInsets.fromLTRB(18, 20, 18, 20),
                decoration: BoxDecoration(
                  color: AppColors.surfaceFor(context),
                  borderRadius: BorderRadius.circular(26),
                  border: Border.all(color: AppColors.borderFor(context)),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x140F5138),
                      blurRadius: 18,
                      offset: Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _SectionLabel(label: 'DESIGN STORY'),
                    const SizedBox(height: 10),
                    _Field(
                      controller: _title,
                      label: 'Design title',
                      hint: 'e.g. Warm minimal courtyard residence',
                      icon: Icons.title_rounded,
                    ),
                    const SizedBox(height: 13),
                    DropdownButtonFormField<String>(
                      initialValue: _category,
                      decoration: _decoration(
                        label: 'Category',
                        icon: Icons.category_outlined,
                      ),
                      items: _categories
                          .map(
                            (item) => DropdownMenuItem(
                              value: item,
                              child: Text(item),
                            ),
                          )
                          .toList(),
                      onChanged: _saving
                          ? null
                          : (value) => setState(() => _category = value!),
                    ),
                    const SizedBox(height: 13),
                    _Field(
                      controller: _description,
                      label: 'Complete description',
                      hint:
                          'Explain the concept, materials, mood, and design intent.',
                      icon: Icons.notes_rounded,
                      maxLines: 5,
                    ),
                    const SizedBox(height: 24),
                    _SectionLabel(label: 'DISCOVERABILITY'),
                    const SizedBox(height: 10),
                    _Field(
                      controller: _tags,
                      label: 'Tags',
                      hint: 'modern, luxury, natural light, facade',
                      icon: Icons.sell_outlined,
                      helper: 'Separate tags with commas.',
                    ),
                    const SizedBox(height: 13),
                    _Field(
                      controller: _features,
                      label: 'Key features',
                      hint: 'Courtyard, double-height lounge, stone facade',
                      icon: Icons.auto_awesome_outlined,
                      helper: 'Add the features homeowners should notice.',
                    ),
                    const SizedBox(height: 24),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEAF4EF),
                        borderRadius: BorderRadius.circular(17),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.verified_user_outlined,
                            color: Color(0xFF3F8062),
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Your design will be marked as an architect submission and sent to the Admin approval queue before homeowners can see it.',
                              style: TextStyle(
                                color: muted,
                                height: 1.35,
                                fontSize: 12.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    FilledButton.icon(
                      onPressed: _saving ? null : _submit,
                      icon: _saving
                          ? const SizedBox(
                              width: 19,
                              height: 19,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.cloud_upload_outlined),
                      label: Text(
                        _saving ? 'Uploading securely…' : 'Submit design',
                      ),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(57),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _decoration({
    required String label,
    required IconData icon,
  }) => InputDecoration(
    labelText: label,
    contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
    prefixIcon: Icon(icon, color: const Color(0xFF3F8062)),
    filled: true,
    fillColor: AppColors.surfaceFor(context),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(17),
      borderSide: BorderSide(color: AppColors.borderFor(context)),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(17),
      borderSide: BorderSide(color: AppColors.borderFor(context)),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(17),
      borderSide: const BorderSide(color: Color(0xFF3F8062), width: 1.7),
    ),
  );
}

class _UploadHero extends StatelessWidget {
  const _UploadHero({required this.count, required this.onTap});
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(25),
      child: Ink(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: AppColors.primaryGrGradient,
          borderRadius: BorderRadius.circular(25),
          boxShadow: const [
            BoxShadow(
              color: Color(0x263F8062),
              blurRadius: 19,
              offset: Offset(0, 9),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: .16),
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Icon(
                Icons.add_photo_alternate_outlined,
                color: Colors.white,
                size: 29,
              ),
            ),
            const SizedBox(width: 14),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Select visual assets',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Choose up to 12 JPG, PNG, or WebP images.',
                    style: TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ],
              ),
            ),
            Text(
              '$count/12',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _ImageThumb extends StatelessWidget {
  const _ImageThumb({
    required this.file,
    required this.index,
    required this.onRemove,
  });
  final XFile file;
  final int index;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Container(
        width: 94,
        height: 94,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: const Color(0xFFEAF4EF),
          borderRadius: BorderRadius.circular(16),
        ),
        child: FutureBuilder(
          future: file.readAsBytes(),
          builder: (context, snapshot) => snapshot.hasData
              ? Image.memory(snapshot.data!, fit: BoxFit.cover)
              : const Icon(Icons.image_outlined, color: Color(0xFF3F8062)),
        ),
      ),
      Positioned(
        left: 6,
        bottom: 6,
        child: CircleAvatar(
          radius: 11,
          backgroundColor: Colors.black54,
          child: Text(
            '${index + 1}',
            style: const TextStyle(color: Colors.white, fontSize: 10),
          ),
        ),
      ),
      Positioned(
        top: 4,
        right: 4,
        child: GestureDetector(
          onTap: onRemove,
          child: const CircleAvatar(
            radius: 12,
            backgroundColor: Colors.black54,
            child: Icon(Icons.close_rounded, color: Colors.white, size: 14),
          ),
        ),
      ),
    ],
  );
}

class _Field extends StatelessWidget {
  const _Field({
    required this.controller,
    required this.label,
    required this.hint,
    required this.icon,
    this.maxLines = 1,
    this.helper,
  });
  final TextEditingController controller;
  final String label;
  final String hint;
  final IconData icon;
  final int maxLines;
  final String? helper;

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    maxLines: maxLines,
    style: const TextStyle(fontWeight: FontWeight.w700),
    decoration: InputDecoration(
      labelText: label,
      hintText: hint,
      helperText: helper,
      contentPadding: EdgeInsets.fromLTRB(
        maxLines > 1 ? 18 : 16,
        17,
        16,
        maxLines > 1 ? 18 : 16,
      ),
      prefixIcon: Padding(
        padding: const EdgeInsets.only(bottom: 1),
        child: Icon(icon, color: const Color(0xFF3F8062)),
      ),
      alignLabelWithHint: maxLines > 1,
      filled: true,
      fillColor: AppColors.surfaceFor(context),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(17),
        borderSide: BorderSide(color: AppColors.borderFor(context)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(17),
        borderSide: BorderSide(color: AppColors.borderFor(context)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(17),
        borderSide: const BorderSide(color: Color(0xFF3F8062), width: 1.7),
      ),
    ),
  );
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) => Text(
    label,
    style: TextStyle(
      color: AppColors.mutedFor(context),
      fontSize: 10,
      fontWeight: FontWeight.w900,
      letterSpacing: 1.3,
    ),
  );
}

class _BackButton extends StatelessWidget {
  const _BackButton({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.surfaceFor(context),
    shape: const CircleBorder(),
    elevation: 3,
    child: InkWell(
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: const SizedBox(
        width: 48,
        height: 48,
        child: Icon(Icons.arrow_back_ios_new_rounded, size: 18),
      ),
    ),
  );
}
