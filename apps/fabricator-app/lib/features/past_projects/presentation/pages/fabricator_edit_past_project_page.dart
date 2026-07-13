import 'package:app/core/di/injector.dart';
import 'package:app/core/router/route_payloads.dart';
import 'package:app/features/past_projects/domain/entities/fabricator_past_project.dart';
import 'package:app/features/past_projects/presentation/cubit/fabricator_past_projects_cubit.dart';
import 'package:app/features/past_projects/presentation/widgets/past_project_cover_image.dart';
import 'package:app/features/shell/presentation/widgets/fabricator_back_title_header_row.dart';
import 'package:app/shared/widgets/responsive_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';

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
  final _completedOnController = TextEditingController();
  final _priceController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _tagsController = TextEditingController();

  List<String> _imageUris = <String>[];
  FabricatorPastProject? _loadedProject;

  @override
  void dispose() {
    _titleController.dispose();
    _summaryController.dispose();
    _locationController.dispose();
    _completedOnController.dispose();
    _priceController.dispose();
    _descriptionController.dispose();
    _tagsController.dispose();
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
    _completedOnController.text = project.completedOn;
    _priceController.text = project.priceLabel;
    _descriptionController.text = project.description;
    _tagsController.text = project.tags.join(', ');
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
    final cubit = context.read<FabricatorPastProjectsCubit>();
    final router = GoRouter.of(context);
    final base = _loadedProject;
    final project = FabricatorPastProject(
      id: base?.id ?? 'pp-${DateTime.now().millisecondsSinceEpoch.toString()}',
      title: _titleController.text.trim(),
      summary: _summaryController.text.trim(),
      description: _descriptionController.text.trim(),
      locationLabel: _locationController.text.trim(),
      completedOn: _completedOnController.text.trim(),
      priceLabel: _priceController.text.trim(),
      displayOrder: base?.displayOrder ?? cubit.state.projects.length,
      tags: _tagsController.text
          .split(',')
          .map((tag) => tag.trim())
          .where((tag) => tag.isNotEmpty)
          .toList(growable: false),
      imageUris: List<String>.from(_imageUris),
      isPublishedOnProfile: true,
    );
    await cubit.saveProject(project);
    if (!mounted) {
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
                                            SizedBox(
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
                                            SizedBox(width: data.sx(10)),
                                            Expanded(
                                              child: Text(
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
                                                  fontWeight: FontWeight.w600,
                                                ),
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
                                _field(
                                  controller: _completedOnController,
                                  label: 'Completed On',
                                  hintText: '2026-06-21',
                                ),
                                _field(
                                  controller: _priceController,
                                  label: 'Price Label',
                                  hintText: 'PKR 485,000',
                                ),
                                _field(
                                  controller: _tagsController,
                                  label: 'Tags',
                                  hintText: 'main_gate, steel, powder_coated',
                                ),
                                _field(
                                  controller: _descriptionController,
                                  label: 'Description',
                                  maxLines: 5,
                                ),
                                SizedBox(height: data.sy(16)),
                                Text(
                                  'TODO(remote-past-projects): Replace the seeded '
                                  'session-backed repository with Firestore and '
                                  'Storage writes that follow the proposed shared '
                                  'contract in backend/firebase/migrations/2026-07-13-001-fabricator-profile-past-projects-flow.md.',
                                  style: GoogleFonts.poppins(
                                    color: const Color(0xFF7A8391),
                                    fontSize: data.sp(11).clamp(10.0, 11.0),
                                    height: 1.45,
                                  ),
                                ),
                                SizedBox(height: data.sy(18)),
                                SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF4C8F70),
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
                                    onPressed: () => _saveProject(context),
                                    child: Text(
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
}
