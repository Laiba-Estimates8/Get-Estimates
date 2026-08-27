import 'package:app/core/di/injector.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/core/router/route_payloads.dart';
import 'package:app/features/past_projects/domain/entities/fabricator_past_project.dart';
import 'package:app/features/past_projects/presentation/cubit/fabricator_past_projects_cubit.dart';
import 'package:app/features/past_projects/presentation/widgets/past_project_cover_image.dart';
import 'package:app/features/shell/presentation/widgets/fabricator_back_title_header_row.dart';
import 'package:app/shared/widgets/app_status_snackbar.dart';
import 'package:app/shared/widgets/responsive_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

class FabricatorEditPastProjectPage extends StatefulWidget {
  const FabricatorEditPastProjectPage({super.key});

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  @override
  State<FabricatorEditPastProjectPage> createState() =>
      _FabricatorEditPastProjectPageState();
}

class _FabricatorEditPastProjectPageState
    extends State<FabricatorEditPastProjectPage> {
  final _picker = ImagePicker();
  final _titleController = TextEditingController();
  final _summaryController = TextEditingController();
  final _locationController = TextEditingController();
  final _startedOnController = TextEditingController();
  final _completedOnController = TextEditingController();
  final _priceController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _tagSearchController = TextEditingController();

  List<String> _imageUris = <String>[];
  List<String> _selectedTags = <String>[];
  FabricatorPastProject? _loadedProject;
  bool _saveInFlight = false;

  static const List<_PastProjectTagOption> _tagOptions =
      <_PastProjectTagOption>[
        _PastProjectTagOption(slug: 'main_gate', label: 'Main Gate'),
        _PastProjectTagOption(slug: 'steel', label: 'Steel'),
        _PastProjectTagOption(slug: 'iron', label: 'Iron'),
        _PastProjectTagOption(slug: 'aluminum', label: 'Aluminum'),
        _PastProjectTagOption(slug: 'upvc', label: 'UPVC'),
        _PastProjectTagOption(slug: 'windows', label: 'Windows'),
        _PastProjectTagOption(slug: 'doors', label: 'Doors'),
        _PastProjectTagOption(slug: 'railings', label: 'Railings'),
        _PastProjectTagOption(slug: 'grills', label: 'Grills'),
        _PastProjectTagOption(slug: 'balcony', label: 'Balcony'),
        _PastProjectTagOption(slug: 'staircase', label: 'Staircase'),
        _PastProjectTagOption(slug: 'safety_grills', label: 'Safety Grills'),
        _PastProjectTagOption(slug: 'powder_coated', label: 'Powder Coated'),
        _PastProjectTagOption(slug: 'laser_cut', label: 'Laser Cut'),
        _PastProjectTagOption(slug: 'double_glazed', label: 'Double Glazed'),
        _PastProjectTagOption(slug: 'residential', label: 'Residential'),
        _PastProjectTagOption(slug: 'commercial', label: 'Commercial'),
        _PastProjectTagOption(slug: 'renovation', label: 'Renovation'),
      ];

  @override
  void dispose() {
    _titleController.dispose();
    _summaryController.dispose();
    _locationController.dispose();
    _startedOnController.dispose();
    _completedOnController.dispose();
    _priceController.dispose();
    _descriptionController.dispose();
    _tagSearchController.dispose();
    super.dispose();
  }

  void _applyProject(FabricatorPastProject? project) {
    if (project == null || _loadedProject?.id == project.id) {
      return;
    }
    _loadedProject = project;
    _titleController.text = project.title;
    _summaryController.text = project.summary;
    _locationController.text = project.locationLabel;
    _startedOnController.text = project.startedOn;
    _completedOnController.text = project.completedOn;
    _priceController.text = project.priceLabel;
    _descriptionController.text = project.description;
    _selectedTags = _dedupeTags(project.tags);
    _imageUris = List<String>.from(project.imageUris);
  }

  Future<void> _pickImages() async {
    final picked = await _picker.pickMultiImage(imageQuality: 90);
    if (picked.isEmpty) {
      return;
    }
    setState(() {
      _imageUris = <String>[
        ..._imageUris,
        ...picked
            .map((item) => item.path)
            .where((path) => path.trim().isNotEmpty),
      ];
    });
  }

  Future<void> _replaceImage(int index) async {
    final picked = await _picker.pickImage(
      imageQuality: 90,
      source: ImageSource.gallery,
    );
    final path = picked?.path.trim() ?? '';
    if (path.isEmpty) {
      return;
    }
    setState(() {
      final next = List<String>.from(_imageUris);
      next[index] = path;
      _imageUris = next;
    });
  }

  Future<void> _selectDate(TextEditingController controller) async {
    final now = DateTime.now();
    final initialDate = _parseDate(controller.text) ?? now;
    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(now.year - 20),
      lastDate: DateTime(now.year + 5),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
              primary: const Color(0xFF4C8F70),
              onPrimary: Colors.white,
            ),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
    if (picked == null) {
      return;
    }
    controller.text = DateFormat('yyyy-MM-dd').format(picked);
  }

  DateTime? _parseDate(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      return null;
    }
    try {
      return DateFormat('yyyy-MM-dd').parseStrict(trimmed);
    } catch (_) {
      return null;
    }
  }

  void _openImagePreview(int initialIndex) {
    if (_imageUris.isEmpty) {
      return;
    }
    showDialog<void>(
      context: context,
      builder: (context) {
        return Dialog.fullscreen(
          backgroundColor: Colors.black,
          child: _PastProjectImagePreview(
            imageUris: _imageUris,
            initialIndex: initialIndex,
          ),
        );
      },
    );
  }

  void _toggleTag(String tag) {
    final normalized = _normalizeTagSlug(tag);
    if (normalized.isEmpty) {
      return;
    }
    setState(() {
      if (_selectedTags.contains(normalized)) {
        _selectedTags = _selectedTags
            .where((item) => item != normalized)
            .toList(growable: false);
      } else {
        _selectedTags = <String>[..._selectedTags, normalized];
      }
    });
  }

  void _addSearchedTag() {
    final normalized = _normalizeTagSlug(_tagSearchController.text);
    if (normalized.isEmpty || _selectedTags.contains(normalized)) {
      return;
    }
    setState(() {
      _selectedTags = <String>[..._selectedTags, normalized];
      _tagSearchController.clear();
    });
  }

  List<String> _dedupeTags(List<String> tags) {
    final seen = <String>{};
    final deduped = <String>[];
    for (final tag in tags) {
      final normalized = _normalizeTagSlug(tag);
      if (normalized.isEmpty || seen.contains(normalized)) {
        continue;
      }
      seen.add(normalized);
      deduped.add(normalized);
    }
    return deduped;
  }

  String _normalizeTagSlug(String value) {
    return value
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'_+'), '_')
        .replaceAll(RegExp(r'^_|_$'), '');
  }

  void _moveImage(int index, int offset) {
    final target = index + offset;
    if (target < 0 || target >= _imageUris.length) {
      return;
    }
    setState(() {
      final next = List<String>.from(_imageUris);
      final item = next.removeAt(index);
      next.insert(target, item);
      _imageUris = next;
    });
  }

  Future<void> _saveProject(BuildContext context) async {
    if (_saveInFlight) {
      return;
    }
    final cubit = context.read<FabricatorPastProjectsCubit>();
    final router = GoRouter.of(context);
    final base = _loadedProject;
    final project = FabricatorPastProject(
      id: base?.id ?? 'pp-${DateTime.now().millisecondsSinceEpoch.toString()}',
      title: _titleController.text.trim(),
      summary: _summaryController.text.trim(),
      description: _descriptionController.text.trim(),
      locationLabel: _locationController.text.trim(),
      startedOn: _startedOnController.text.trim(),
      completedOn: _completedOnController.text.trim(),
      priceLabel: _priceController.text.trim(),
      displayOrder: base?.displayOrder ?? cubit.state.projects.length,
      tags: List<String>.from(_selectedTags),
      imageUris: List<String>.from(_imageUris),
      isPublishedOnProfile: true,
    );
    setState(() => _saveInFlight = true);
    AppStatusSnackBar.showLoading(
      context,
      message: 'Saving past project and uploading images...',
    );
    final saved = await cubit.saveProject(project);
    if (!mounted || !context.mounted) {
      return;
    }
    setState(() => _saveInFlight = false);
    if (!saved) {
      AppStatusSnackBar.show(
        context,
        message: cubit.state.error ?? 'Failed to save past project.',
        type: AppStatusSnackBarType.error,
      );
      return;
    }
    AppStatusSnackBar.show(
      context,
      message: 'Past project saved successfully.',
      type: AppStatusSnackBarType.success,
    );
    await Future<void>.delayed(const Duration(milliseconds: 650));
    if (!mounted || !context.mounted) {
      return;
    }
    if (router.canPop()) {
      router.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final payload = FabricatorPastProjectRoutePayload.fromObject(
      GoRouterState.of(context).extra,
    );
    return BlocProvider(
      create: (_) => getIt<FabricatorPastProjectsCubit>()..initialize(),
      child: ResponsivePage(
        designWidth: FabricatorEditPastProjectPage._designWidth,
        designHeight: FabricatorEditPastProjectPage._designHeight,
        backgroundColor: const Color(0xFFF7FAF8),
        statusBarForegroundColor: Colors.black,
        builder: (context, data) {
          return Scaffold(
            backgroundColor: const Color(0xFFF7FAF8),
            body: SafeArea(
              child: FutureBuilder<FabricatorPastProject?>(
                future: payload.projectId.isEmpty
                    ? Future<FabricatorPastProject?>.value(null)
                    : context.read<FabricatorPastProjectsCubit>().loadProject(
                        payload.projectId,
                      ),
                builder: (context, snapshot) {
                  _applyProject(snapshot.data);
                  return Padding(
                    padding: EdgeInsets.fromLTRB(
                      data.sx(16),
                      data.sy(14),
                      data.sx(16),
                      data.sy(16),
                    ),
                    child: Column(
                      children: [
                        FabricatorBackTitleHeaderRow(
                          data: data,
                          title: payload.projectId.isEmpty
                              ? 'Add Past Project'
                              : 'Edit Past Project',
                          foregroundColor: Colors.black,
                          onBack: () {
                            if (context.canPop()) {
                              context.pop();
                            }
                          },
                        ),
                        SizedBox(height: data.sy(14)),
                        Expanded(
                          child: SingleChildScrollView(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Project Images',
                                  style: GoogleFonts.poppins(
                                    color: const Color(0xFF11151D),
                                    fontSize: data.sp(16).clamp(14.0, 16.0),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                SizedBox(height: data.sy(10)),
                                if (_imageUris.isEmpty)
                                  Container(
                                    width: double.infinity,
                                    height: data.sy(120),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(
                                        data.sr(18),
                                      ),
                                      border: Border.all(
                                        color: const Color.fromRGBO(
                                          17,
                                          21,
                                          29,
                                          0.08,
                                        ),
                                      ),
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      'No images added yet.',
                                      style: GoogleFonts.poppins(
                                        color: const Color(0xFF7A8391),
                                        fontSize: data.sp(12).clamp(11.0, 12.0),
                                      ),
                                    ),
                                  )
                                else
                                  Column(
                                    children: List.generate(_imageUris.length, (
                                      index,
                                    ) {
                                      final uri = _imageUris[index];
                                      return Container(
                                        margin: EdgeInsets.only(
                                          bottom: data.sy(10),
                                        ),
                                        padding: EdgeInsets.all(data.sx(10)),
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius: BorderRadius.circular(
                                            data.sr(16),
                                          ),
                                          border: Border.all(
                                            color: const Color.fromRGBO(
                                              17,
                                              21,
                                              29,
                                              0.08,
                                            ),
                                          ),
                                        ),
                                        child: Row(
                                          children: [
                                            InkWell(
                                              borderRadius:
                                                  BorderRadius.circular(
                                                    data.sr(12),
                                                  ),
                                              onTap: () =>
                                                  _openImagePreview(index),
                                              child: SizedBox(
                                                width: data.sx(76),
                                                height: data.sy(76),
                                                child: PastProjectCoverImage(
                                                  uri: uri,
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                        data.sr(12),
                                                      ),
                                                ),
                                              ),
                                            ),
                                            SizedBox(width: data.sx(10)),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    index == 0
                                                        ? 'Cover image'
                                                        : 'Gallery image ${index + 1}',
                                                    style: GoogleFonts.poppins(
                                                      color: const Color(
                                                        0xFF11151D,
                                                      ),
                                                      fontSize: data
                                                          .sp(13)
                                                          .clamp(12.0, 13.0),
                                                      fontWeight:
                                                          FontWeight.w600,
                                                    ),
                                                  ),
                                                  SizedBox(height: data.sy(2)),
                                                  Text(
                                                    'Tap image to preview',
                                                    style: GoogleFonts.poppins(
                                                      color: const Color(
                                                        0xFF7A8391,
                                                      ),
                                                      fontSize: data
                                                          .sp(10.5)
                                                          .clamp(10.0, 11.0),
                                                    ),
                                                  ),
                                                  SizedBox(height: data.sy(6)),
                                                  TextButton.icon(
                                                    style: TextButton.styleFrom(
                                                      padding: EdgeInsets.zero,
                                                      minimumSize: Size.zero,
                                                      tapTargetSize:
                                                          MaterialTapTargetSize
                                                              .shrinkWrap,
                                                      foregroundColor:
                                                          const Color(
                                                            0xFF4C8F70,
                                                          ),
                                                    ),
                                                    onPressed: () =>
                                                        _replaceImage(index),
                                                    icon: const Icon(
                                                      Icons
                                                          .swap_horizontal_circle_outlined,
                                                      size: 16,
                                                    ),
                                                    label: Text(
                                                      'Replace',
                                                      style:
                                                          GoogleFonts.poppins(
                                                            fontSize: 11,
                                                            fontWeight:
                                                                FontWeight.w600,
                                                          ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            IconButton(
                                              onPressed: index == 0
                                                  ? null
                                                  : () => _moveImage(index, -1),
                                              icon: const Icon(
                                                Icons.arrow_upward_rounded,
                                              ),
                                            ),
                                            IconButton(
                                              onPressed:
                                                  index == _imageUris.length - 1
                                                  ? null
                                                  : () => _moveImage(index, 1),
                                              icon: const Icon(
                                                Icons.arrow_downward_rounded,
                                              ),
                                            ),
                                            IconButton(
                                              onPressed: () {
                                                setState(() {
                                                  final next =
                                                      List<String>.from(
                                                        _imageUris,
                                                      );
                                                  next.removeAt(index);
                                                  _imageUris = next;
                                                });
                                              },
                                              icon: const Icon(
                                                Icons.delete_outline_rounded,
                                              ),
                                            ),
                                          ],
                                        ),
                                      );
                                    }),
                                  ),
                                SizedBox(height: data.sy(10)),
                                OutlinedButton.icon(
                                  onPressed: _pickImages,
                                  icon: const Icon(
                                    Icons.photo_library_outlined,
                                  ),
                                  label: const Text('Add Images'),
                                ),
                                SizedBox(height: data.sy(18)),
                                _field(
                                  controller: _titleController,
                                  label: 'Title',
                                ),
                                _field(
                                  controller: _summaryController,
                                  label: 'Summary',
                                  maxLines: 2,
                                ),
                                _field(
                                  controller: _locationController,
                                  label: 'Location',
                                ),
                                _dateField(
                                  controller: _startedOnController,
                                  label: 'Starting date',
                                  hintText: '2026-06-05',
                                ),
                                _dateField(
                                  controller: _completedOnController,
                                  label: 'Project completion date',
                                  hintText: '2026-06-21',
                                ),
                                _field(
                                  controller: _priceController,
                                  label: 'Estimated price',
                                  hintText: 'PKR 485,000',
                                ),
                                _tagSelector(data),
                                _field(
                                  controller: _descriptionController,
                                  label: 'Description',
                                  maxLines: 5,
                                ),
                                SizedBox(height: data.sy(18)),
                                SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.primaryGrStart,
                                      foregroundColor: Colors.white,
                                      padding: EdgeInsets.symmetric(
                                        vertical: data.sy(14),
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(
                                          data.sr(14),
                                        ),
                                      ),
                                    ),
                                    onPressed: _saveInFlight
                                        ? null
                                        : () => _saveProject(context),
                                    child: _saveInFlight
                                        ? const SizedBox(
                                            width: 20,
                                            height: 20,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2.2,
                                              valueColor:
                                                  AlwaysStoppedAnimation<Color>(
                                                    Colors.white,
                                                  ),
                                            ),
                                          )
                                        : Text(
                                            'Save Past Project',
                                            style: GoogleFonts.poppins(
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    String? hintText,
    int maxLines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GoogleFonts.poppins(
              color: const Color(0xFF11151D),
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: controller,
            maxLines: maxLines,
            decoration: InputDecoration(
              hintText: hintText,
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(
                  color: Color.fromRGBO(17, 21, 29, 0.08),
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(
                  color: Color.fromRGBO(17, 21, 29, 0.08),
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: Color(0xFF4C8F70)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _dateField({
    required TextEditingController controller,
    required String label,
    String? hintText,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GoogleFonts.poppins(
              color: const Color(0xFF11151D),
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: controller,
            readOnly: true,
            onTap: () => _selectDate(controller),
            decoration: InputDecoration(
              hintText: hintText,
              filled: true,
              fillColor: Colors.white,
              suffixIcon: IconButton(
                onPressed: () => _selectDate(controller),
                icon: const Icon(
                  Icons.calendar_month_outlined,
                  color: Color(0xFF4C8F70),
                ),
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(
                  color: Color.fromRGBO(17, 21, 29, 0.08),
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(
                  color: Color.fromRGBO(17, 21, 29, 0.08),
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: Color(0xFF4C8F70)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tagSelector(ResponsivePageData data) {
    final query = _tagSearchController.text.trim().toLowerCase();
    final filteredOptions = _tagOptions
        .where((option) {
          if (query.isEmpty) {
            return true;
          }
          return option.label.toLowerCase().contains(query) ||
              option.slug.toLowerCase().contains(query);
        })
        .toList(growable: false);
    final normalizedQuery = _normalizeTagSlug(query);
    final canAddSearch =
        normalizedQuery.isNotEmpty && !_selectedTags.contains(normalizedQuery);

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Tags',
            style: GoogleFonts.poppins(
              color: const Color(0xFF11151D),
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _tagSearchController,
            onChanged: (_) => setState(() {}),
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _addSearchedTag(),
            decoration: InputDecoration(
              hintText: 'Search tags like gate, steel, grills',
              filled: true,
              fillColor: Colors.white,
              prefixIcon: const Icon(
                Icons.search_rounded,
                color: Color(0xFF7A8391),
              ),
              suffixIcon: _tagSearchController.text.trim().isEmpty
                  ? null
                  : IconButton(
                      onPressed: () {
                        setState(() => _tagSearchController.clear());
                      },
                      icon: const Icon(Icons.close_rounded),
                    ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(
                  color: Color.fromRGBO(17, 21, 29, 0.08),
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(
                  color: Color.fromRGBO(17, 21, 29, 0.08),
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: Color(0xFF4C8F70)),
              ),
            ),
          ),
          SizedBox(height: data.sy(10)),
          if (_selectedTags.isEmpty)
            Text(
              'No tags selected yet.',
              style: GoogleFonts.poppins(
                color: const Color(0xFF7A8391),
                fontSize: data.sp(11).clamp(10.0, 11.0),
              ),
            )
          else
            Wrap(
              spacing: data.sx(8),
              runSpacing: data.sy(8),
              children: _selectedTags
                  .map((tag) {
                    return InputChip(
                      label: Text(_tagLabel(tag)),
                      selected: true,
                      onDeleted: () => _toggleTag(tag),
                      deleteIcon: const Icon(Icons.close_rounded, size: 16),
                      selectedColor: const Color.fromRGBO(76, 143, 112, 0.16),
                      checkmarkColor: const Color(0xFF4C8F70),
                      labelStyle: GoogleFonts.poppins(
                        color: const Color(0xFF264D3A),
                        fontSize: data.sp(11.5).clamp(10.5, 12.0),
                        fontWeight: FontWeight.w600,
                      ),
                      side: const BorderSide(
                        color: Color.fromRGBO(76, 143, 112, 0.32),
                      ),
                    );
                  })
                  .toList(growable: false),
            ),
          SizedBox(height: data.sy(10)),
          Wrap(
            spacing: data.sx(8),
            runSpacing: data.sy(8),
            children: [
              ...filteredOptions.map((option) {
                final selected = _selectedTags.contains(option.slug);
                return FilterChip(
                  label: Text(option.label),
                  selected: selected,
                  onSelected: (_) => _toggleTag(option.slug),
                  selectedColor: const Color(0xFF4C8F70),
                  checkmarkColor: Colors.white,
                  backgroundColor: Colors.white,
                  labelStyle: GoogleFonts.poppins(
                    color: selected ? Colors.white : const Color(0xFF364153),
                    fontSize: data.sp(11.5).clamp(10.5, 12.0),
                    fontWeight: FontWeight.w600,
                  ),
                  side: BorderSide(
                    color: selected
                        ? const Color(0xFF4C8F70)
                        : const Color.fromRGBO(17, 21, 29, 0.12),
                  ),
                );
              }),
              if (canAddSearch)
                ActionChip(
                  avatar: const Icon(Icons.add_rounded, size: 16),
                  label: Text('Add "${_tagLabel(normalizedQuery)}"'),
                  onPressed: _addSearchedTag,
                  backgroundColor: const Color.fromRGBO(76, 143, 112, 0.10),
                  labelStyle: GoogleFonts.poppins(
                    color: const Color(0xFF4C8F70),
                    fontSize: data.sp(11.5).clamp(10.5, 12.0),
                    fontWeight: FontWeight.w600,
                  ),
                  side: const BorderSide(
                    color: Color.fromRGBO(76, 143, 112, 0.24),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  String _tagLabel(String slug) {
    for (final option in _tagOptions) {
      if (option.slug == slug) {
        return option.label;
      }
    }
    final words = slug
        .replaceAll(RegExp(r'[_-]+'), ' ')
        .split(RegExp(r'\s+'))
        .where((word) => word.trim().isNotEmpty)
        .map(
          (word) =>
              '${word[0].toUpperCase()}${word.substring(1).toLowerCase()}',
        )
        .toList(growable: false);
    return words.join(' ');
  }
}

class _PastProjectTagOption {
  const _PastProjectTagOption({required this.slug, required this.label});

  final String slug;
  final String label;
}

class _PastProjectImagePreview extends StatefulWidget {
  const _PastProjectImagePreview({
    required this.imageUris,
    required this.initialIndex,
  });

  final List<String> imageUris;
  final int initialIndex;

  @override
  State<_PastProjectImagePreview> createState() =>
      _PastProjectImagePreviewState();
}

class _PastProjectImagePreviewState extends State<_PastProjectImagePreview> {
  late final PageController _controller;
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex.clamp(0, widget.imageUris.length - 1);
    _controller = PageController(initialPage: _currentIndex);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Stack(
        children: [
          PageView.builder(
            controller: _controller,
            itemCount: widget.imageUris.length,
            onPageChanged: (index) {
              setState(() => _currentIndex = index);
            },
            itemBuilder: (context, index) {
              return InteractiveViewer(
                minScale: 0.8,
                maxScale: 4,
                child: Center(
                  child: PastProjectCoverImage(
                    uri: widget.imageUris[index],
                    fit: BoxFit.contain,
                  ),
                ),
              );
            },
          ),
          Positioned(
            top: 12,
            left: 12,
            child: IconButton.filled(
              style: IconButton.styleFrom(
                backgroundColor: const Color.fromRGBO(255, 255, 255, 0.14),
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.close_rounded),
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 20,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: const Color.fromRGBO(0, 0, 0, 0.58),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                'Image ${_currentIndex + 1} of ${widget.imageUris.length}',
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
