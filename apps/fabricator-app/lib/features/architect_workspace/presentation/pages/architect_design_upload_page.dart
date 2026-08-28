import 'package:app/features/architect_workspace/data/architect_workspace_store.dart';
import 'package:app/features/architect_workspace/domain/architect_design_taxonomy.dart';
import 'package:app/features/architect_workspace/presentation/widgets/architect_form_widgets.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

class ArchitectDesignUploadPage extends StatefulWidget {
  const ArchitectDesignUploadPage({
    required this.onBack,
    required this.onUploaded,
    super.key,
  });

  final VoidCallback onBack;
  final VoidCallback onUploaded;

  @override
  State<ArchitectDesignUploadPage> createState() =>
      _ArchitectDesignUploadPageState();
}

class _ArchitectDesignUploadPageState extends State<ArchitectDesignUploadPage> {
  static const _categories = ArchitectDesignTaxonomy.categories;

  final _title = TextEditingController();
  final _description = TextEditingController();
  final _tags = TextEditingController();
  final _features = TextEditingController();
  final _store = ArchitectWorkspaceStore.instance;

  List<XFile> _files = const [];
  String _categoryId = _categories.first.id;
  String? _subcategoryId;
  bool _saving = false;

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _tags.dispose();
    _features.dispose();
    super.dispose();
  }

  Future<void> _pickImages() async {
    try {
      final selected = await ImagePicker().pickMultiImage(
        imageQuality: 90,
        limit: 12,
      );
      if (!mounted || selected.isEmpty) return;
      setState(() => _files = selected.take(12).toList(growable: false));
    } catch (error) {
      if (mounted) _message('Could not select visuals: $error');
    }
  }

  Future<void> _submit() async {
    final title = _title.text.trim();
    final description = _description.text.trim();
    if (_files.isEmpty) {
      _message('Add at least one design visual.');
      return;
    }
    if (title.isEmpty || description.isEmpty) {
      _message('Add a title and description.');
      return;
    }

    setState(() => _saving = true);
    try {
      await _store.saveDesignSet(
        files: _files,
        title: title,
        categoryId: _categoryId,
        subcategoryId: _subcategoryId,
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

  void _removeFile(int index) {
    setState(() {
      final next = [..._files]..removeAt(index);
      _files = next;
    });
  }

  void _message(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return ArchitectFormPage(
      title: 'Upload design',
      subtitle: 'Add clear visuals and simple design details.',
      onBack: widget.onBack,
      children: [
        ArchitectFormSection(
          title: 'Visuals',
          subtitle: 'Choose up to 12 images. The first image is the cover.',
          child: Column(
            children: [
              ArchitectMediaPicker(
                count: _files.length,
                onTap: _pickImages,
                enabled: !_saving,
                title: _files.isEmpty
                    ? 'Choose design images'
                    : 'Change images',
              ),
              if (_files.isNotEmpty) ...[
                const SizedBox(height: 12),
                ArchitectSelectedAssets(files: _files, onRemove: _removeFile),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        ArchitectFormSection(
          title: 'Design details',
          child: Column(
            children: [
              ArchitectFormField(
                controller: _title,
                label: 'Design title',
                hint: 'Courtyard residence',
                enabled: !_saving,
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _categoryId,
                decoration: architectInputDecoration(
                  context,
                  label: 'Category',
                ),
                items: _categories
                    .map(
                      (category) => DropdownMenuItem(
                        value: category.id,
                        child: Text(category.label),
                      ),
                    )
                    .toList(growable: false),
                onChanged: _saving
                    ? null
                    : (value) {
                        if (value != null) {
                          setState(() {
                            _categoryId = value;
                            _subcategoryId = null;
                          });
                        }
                      },
              ),
              if (ArchitectDesignTaxonomy.categoryById(
                    _categoryId,
                  )?.hasSubcategories ==
                  true) ...[
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _subcategoryId,
                  decoration: architectInputDecoration(
                    context,
                    label: 'Subcategory',
                  ),
                  hint: const Text('Choose a subcategory'),
                  items: ArchitectDesignTaxonomy.categoryById(_categoryId)!
                      .subcategories
                      .map(
                        (subcategory) => DropdownMenuItem(
                          value: subcategory.id,
                          child: Text(subcategory.label),
                        ),
                      )
                      .toList(growable: false),
                  onChanged: _saving
                      ? null
                      : (value) => setState(() => _subcategoryId = value),
                  validator: (value) => value == null
                      ? 'Choose a subcategory for this category.'
                      : null,
                ),
              ],
              const SizedBox(height: 12),
              ArchitectFormField(
                controller: _description,
                label: 'Description',
                hint: 'Describe the concept, materials and spaces.',
                maxLines: 4,
                enabled: !_saving,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        ArchitectFormSection(
          title: 'Optional details',
          subtitle: 'Comma-separated details improve discovery.',
          child: Column(
            children: [
              ArchitectFormField(
                controller: _tags,
                label: 'Tags',
                hint: 'modern, natural light, facade',
                enabled: !_saving,
              ),
              const SizedBox(height: 12),
              ArchitectFormField(
                controller: _features,
                label: 'Key features',
                hint: 'Courtyard, double-height lounge',
                enabled: !_saving,
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        ArchitectPrimaryButton(
          label: 'Submit for approval',
          icon: Icons.cloud_upload_outlined,
          loading: _saving,
          onPressed: _submit,
        ),
      ],
    );
  }
}
