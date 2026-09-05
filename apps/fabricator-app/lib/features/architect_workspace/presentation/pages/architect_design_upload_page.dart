import '../widgets/architect_description_editor.dart';
import '../widgets/architect_selection_field.dart';
import 'dart:io';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/architect_workspace/data/workspace_design_upload_repository.dart';
import 'package:app/features/architect_workspace/domain/design_upload.dart';
import 'package:app/features/architect_workspace/domain/architect_design_taxonomy.dart';
import 'package:app/features/architect_workspace/presentation/cubit/design_upload_cubit.dart';
import 'package:app/features/architect_workspace/presentation/widgets/architect_form_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

class ArchitectDesignUploadPage extends StatefulWidget {
  const ArchitectDesignUploadPage({
    required this.onBack,
    required this.onUploaded,
    this.submitDesign,
    super.key,
  });
  final VoidCallback onBack, onUploaded;
  final SubmitDesignUpload? submitDesign;
  @override
  State<ArchitectDesignUploadPage> createState() =>
      _ArchitectDesignUploadPageState();
}

class _ArchitectDesignUploadPageState extends State<ArchitectDesignUploadPage> {
  final _title = TextEditingController();
  final _description = RichDescriptionController();
  final _keywords = TextEditingController();
  late final DesignUploadCubit _cubit;
  @override
  void initState() {
    super.initState();
    _cubit = DesignUploadCubit(
      widget.submitDesign ??
          const SubmitDesignUpload(WorkspaceDesignUploadRepository()),
    );
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _keywords.dispose();
    _cubit.close();
    super.dispose();
  }

  Future<void> _pickImages() async {
    try {
      final files = await ImagePicker().pickMultiImage(
        imageQuality: 90,
        limit: 12,
      );
      if (mounted) _cubit.addPhotos(files.map((f) => f.path).toList());
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Pictures could not be opened. Please try again.'),
          ),
        );
      }
    }
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocConsumer<DesignUploadCubit, DesignUploadState>(
    bloc: _cubit,
    listener: (context, state) {
      if (state.complete) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Design submitted for approval.')),
        );
        widget.onUploaded();
      }
    },
    builder: (context, state) {
      final category = ArchitectDesignTaxonomy.categoryById(state.categoryId)!;
      final groups = ArchitectDesignTaxonomy.tagGroups(
        state.categoryId,
        state.subcategoryId,
      );
      return PopScope(
        canPop: !state.saving,
        child: ArchitectFormPage(
          title: 'Upload design',
          subtitle: 'Add pictures, categories and details for review.',
          onBack: state.saving ? () {} : widget.onBack,
          children: [
            ArchitectFormSection(
              title: 'Design pictures',
              subtitle: 'Add up to 12 pictures. Choose one as the cover.',
              child: Column(
                children: [
                  if (state.paths.isNotEmpty) ...[
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 10,
                            mainAxisSpacing: 10,
                          ),
                      itemCount: state.paths.length,
                      itemBuilder: (context, index) => ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.file(
                              File(state.paths[index]),
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => const ColoredBox(
                                color: Color(0xFFEAF0ED),
                                child: Icon(Icons.image_outlined),
                              ),
                            ),
                            Positioned(
                              top: 2,
                              right: 2,
                              child: IconButton.filled(
                                tooltip: 'Remove picture ${index + 1}',
                                icon: const Icon(Icons.close, size: 16),
                                onPressed: state.saving
                                    ? null
                                    : () => _cubit.removePhoto(index),
                              ),
                            ),
                            Positioned(
                              bottom: 4,
                              left: 4,
                              right: 4,
                              child: FilledButton.tonal(
                                onPressed: state.saving || index == 0
                                    ? null
                                    : () => _cubit.makeCover(index),
                                child: Text(
                                  index == 0 ? 'Cover picture' : 'Make cover',
                                  style: const TextStyle(fontSize: 11),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  ArchitectMediaPicker(
                    count: state.paths.length,
                    onTap: _pickImages,
                    enabled: !state.saving && state.paths.length < 12,
                    title: state.paths.isEmpty
                        ? 'Add design pictures'
                        : 'Add more pictures',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            ArchitectFormSection(
              title: 'Review & refine design',
              subtitle: 'Help people find and understand your design.',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ArchitectFormField(
                    controller: _title,
                    label: 'Design title *',
                    hint: 'Textured white twin mirror bath',
                    enabled: !state.saving,
                  ),
                  const SizedBox(height: 14),
                  ArchitectSelectionField(
                    key: const ValueKey('design-category'),
                    label: 'Category *',
                    value: state.categoryId,
                    categoryIcons: true,
                    options: {
                      for (final c in ArchitectDesignTaxonomy.categories)
                        c.id: c.label,
                    },
                    onChanged: state.saving ? null : _cubit.category,
                  ),
                  if (category.hasSubcategories) ...[
                    const SizedBox(height: 14),
                    ArchitectSelectionField(
                      key: ValueKey('subcategory-${category.id}'),
                      label: category.requiredSubcategory
                          ? 'Subcategory *'
                          : 'Subcategory (optional)',
                      value: state.subcategoryId,
                      options: {
                        for (final s in category.subcategories) s.id: s.label,
                      },
                      onChanged: state.saving ? null : _cubit.subcategory,
                    ),
                    if (category.requiredSubcategory &&
                        state.subcategoryId == null)
                      const Padding(
                        padding: EdgeInsets.only(top: 8),
                        child: Text(
                          'Required before submitting: subcategory.',
                          style: TextStyle(
                            color: Color(0xFF9C5F13),
                            fontSize: 12,
                          ),
                        ),
                      ),
                  ],
                  const SizedBox(height: 18),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.primaryGrStart.withValues(alpha: .05),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppColors.primaryGrStart.withValues(alpha: .25),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${category.label} tags',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Choose every tag that describes this design.',
                          style: TextStyle(fontSize: 12),
                        ),
                        if (groups.isEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: Text(
                              category.id == 'space_designer' &&
                                      state.subcategoryId == null
                                  ? 'Select a room to see its tags.'
                                  : 'No preset tags for this selection. You can add search keywords below.',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                        for (final group in groups) ...[
                          const SizedBox(height: 14),
                          Text(
                            group.label.toUpperCase(),
                            style: TextStyle(
                              color: AppColors.mutedFor(context),
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            runSpacing: 2,
                            children: group.options
                                .map(
                                  (tag) => FilterChip(
                                    label: Text(
                                      tag,
                                      style: const TextStyle(fontSize: 11),
                                    ),
                                    selected: state.tags.contains(tag),
                                    onSelected: state.saving
                                        ? null
                                        : (_) => _cubit.toggleTag(tag),
                                    selectedColor: AppColors.primaryGrStart
                                        .withValues(alpha: .18),
                                    backgroundColor: AppColors.surfaceFor(
                                      context,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(22),
                                    ),
                                  ),
                                )
                                .toList(),
                          ),
                        ],
                        const SizedBox(height: 10),
                        Text(
                          '${state.tags.length} category tag(s) selected.',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.mutedFor(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  ArchitectDescriptionEditor(
                    controller: _description,
                    label: 'Description *',
                    enabled: !state.saving,
                  ),
                  const SizedBox(height: 14),
                  ArchitectFormField(
                    controller: _keywords,
                    label: 'Search keywords',
                    hint: 'bathroom, twin mirror, white tiles',
                    enabled: !state.saving,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Separate keywords with commas to help people find your design.',
                    style: TextStyle(
                      fontSize: 11,
                      color: AppColors.mutedFor(context),
                    ),
                  ),
                ],
              ),
            ),
            if (state.error != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Text(
                  state.error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            const SizedBox(height: 18),
            ArchitectPrimaryButton(
              label: 'Submit for approval',
              icon: Icons.cloud_upload_outlined,
              loading: state.saving,
              onPressed: () => _cubit.submit(
                _title.text,
                _description.text,
                _keywords.text,
                descriptionHtml: _description.html,
              ),
            ),
          ],
        ),
      );
    },
  );
}
