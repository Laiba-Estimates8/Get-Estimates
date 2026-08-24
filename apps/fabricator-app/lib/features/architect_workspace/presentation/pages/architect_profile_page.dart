import 'package:flutter/material.dart';
import 'package:file_selector/file_selector.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:app/core/di/injector.dart';
import 'package:app/core/router/route_names.dart';
import 'package:app/core/storage/local_storage_service.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/architect_workspace/data/architect_workspace_store.dart';
import 'package:app/features/architect_workspace/presentation/pages/architect_action_sheets.dart';
import 'package:app/features/profile/presentation/pages/fabricator_my_profile_page.dart';
import 'package:app/features/stories/presentation/cubit/fabricator_active_story_cubit.dart';
import 'package:app/shared/widgets/responsive_page.dart';

const _profileGreen = Color(0xFF4F9672);
const _profileDarkGreen = Color(0xFF3F7F62);
const _profileText = Color(0xFF16222A);
const _profileMuted = Color(0xFF5F7380);
const _profileBorder = Color(0xFFDCE7EE);
const _profileCardColor = Color(0xFF224D3D);
const _profileCardBorder = Color(0x335DB184);

class ArchitectProfilePage extends StatefulWidget {
  const ArchitectProfilePage({
    super.key,
    this.onUploadDesign,
    this.onBack,
    this.onSignOut,
  });

  final VoidCallback? onUploadDesign;
  final VoidCallback? onBack;
  final VoidCallback? onSignOut;

  @override
  State<ArchitectProfilePage> createState() => _ArchitectProfilePageState();
}

class _ArchitectProfilePageState extends State<ArchitectProfilePage> {
  final _store = ArchitectWorkspaceStore.instance;
  final _picker = ImagePicker();
  final _nameController = TextEditingController();
  final _studioController = TextEditingController();
  final _roleController = TextEditingController();
  final _locationController = TextEditingController();
  final _bioController = TextEditingController();
  final _specialtiesController = TextEditingController();
  final _completeRateController = TextEditingController();
  final _drawingsRateController = TextEditingController();
  bool _isEditing = false;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    await _store.load();
    if (!mounted) return;
    _copyProfileToControllers();
  }

  void _copyProfileToControllers() {
    _nameController.text = _store.profileName;
    _studioController.text = _store.studioName;
    _roleController.text = _store.profileRole;
    _locationController.text = _store.profileLocation;
    _bioController.text = _store.profileBio;
    _specialtiesController.text = _store.profileSpecialties;
    _completeRateController.text = _store.completePackageRate;
    _drawingsRateController.text = _store.drawingsRate;
  }

  void _startEditing() {
    _copyProfileToControllers();
    setState(() => _isEditing = true);
  }

  void _cancelEditing() {
    _copyProfileToControllers();
    setState(() => _isEditing = false);
  }

  Future<void> _saveInlineProfile() async {
    await _store.updateProfile(
      name: _nameController.text,
      studio: _studioController.text,
      role: _roleController.text,
      location: _locationController.text,
      bio: _bioController.text,
      specialties: _specialtiesController.text,
      completeRate: _completeRateController.text,
      drawingsRate: _drawingsRateController.text,
    );
    if (!mounted) return;
    setState(() => _isEditing = false);
    _notify('Your profile was updated and synced');
  }

  Future<void> _importPortfolio() async {
    final file = await openFile(
      acceptedTypeGroups: [
        XTypeGroup(
          label: 'Portfolio document',
          extensions: ['pdf', 'doc', 'docx'],
        ),
      ],
    );
    if (file == null || !mounted) return;
    try {
      await _store.savePortfolioDocument(
        file: file,
        title: file.name,
        detail: 'Professional portfolio document',
      );
      _notify('Portfolio document uploaded and synced');
    } catch (error) {
      _notify('Portfolio upload failed: $error');
    }
  }

  Future<void> _addProject() async {
    final project = await _showProjectForm();
    if (project == null || !mounted) return;

    List<XFile> assets = const <XFile>[];
    try {
      // file_selector uses the same stable system picker as portfolio import.
      // The Android multi-image picker has been crashing on some devices after
      // the project sheet is dismissed, so do not cross that platform boundary
      // through image_picker here.
      final selected = await openFiles(
        acceptedTypeGroups: [
          XTypeGroup(
            label: 'Project images',
            extensions: ['jpg', 'jpeg', 'png', 'webp'],
            mimeTypes: ['image/jpeg', 'image/png', 'image/webp'],
          ),
        ],
      );
      assets = selected.take(12).toList(growable: false);
      await _store.saveProjectWithAssets(
        title: project.title,
        client: project.client,
        description: project.description,
        assets: assets,
      );
      _notify('Project, description, and assets synced');
    } catch (error) {
      _notify('Project saved, but visual assets could not be added: $error');
    }
  }

  Future<void> _uploadDesign() async {
    final image = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (image == null) return;
    final description = await _showDesignDescription();
    if (description == null || description.trim().isEmpty) {
      _notify('A design description is required');
      return;
    }
    await _store.saveDesign(image, description: description);
    _notify('Design submitted for approval');
  }

  Future<void> _editDesign(String path) async {
    final description = await showArchitectEditorSheet(
      context,
      title: 'Refine design story',
      label: 'Design description',
      initialValue: '',
      hint: 'Style, materials, project context, and what makes it distinctive',
    );
    if (description == null || description.trim().isEmpty) return;
    try {
      await _store.updateDesignDescription(path, description);
      _notify('Design description updated');
    } catch (error) {
      _notify('Design could not be updated: $error');
    }
  }

  Future<void> _deleteDesign(String path) async {
    final shouldDelete = await showArchitectDeleteSheet(
      context,
      title: 'Delete this design?',
      message: 'This removes the design from your library and approval queue.',
    );
    if (!shouldDelete) return;
    try {
      await _store.deleteDesign(path);
      _notify('Design deleted');
    } catch (error) {
      _notify('Design could not be deleted: $error');
    }
  }

  Future<String?> _showDesignDescription() async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Describe your design'),
        content: TextField(
          controller: controller,
          maxLines: 4,
          autofocus: true,
          decoration: const InputDecoration(
            hintText:
                'Style, materials, project context, and what makes it distinctive',
            labelText: 'Design description',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, controller.text),
            child: const Text('Submit design'),
          ),
        ],
      ),
    );
    controller.dispose();
    return result;
  }

  Future<void> _pickProfilePhoto() async {
    final image = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 88,
    );
    if (image == null) return;
    await _store.saveProfilePhoto(image);
    _notify('Profile photo updated and synced');
  }

  Future<({String title, String client, String description})?>
  _showProjectForm() async {
    final titleController = TextEditingController();
    final clientController = TextEditingController();
    final descriptionController = TextEditingController();
    final result =
        await showModalBottomSheet<
          ({String title, String client, String description})
        >(
          context: context,
          isScrollControlled: true,
          showDragHandle: true,
          builder: (sheetContext) => TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 420),
            curve: Curves.easeOutCubic,
            builder: (context, progress, child) => Transform.translate(
              offset: Offset(0, 22 * (1 - progress)),
              child: Opacity(opacity: progress, child: child),
            ),
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                8,
                20,
                MediaQuery.viewInsetsOf(sheetContext).bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF4F9672), Color(0xFF2F7058)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: const Row(
                        children: [
                          CircleAvatar(
                            radius: 25,
                            backgroundColor: Color.fromARGB(51, 255, 255, 255),
                            child: Icon(
                              Icons.auto_awesome_rounded,
                              color: Color.fromARGB(255, 0, 0, 0),
                              size: 26,
                            ),
                          ),
                          SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Create a project',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 21,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                SizedBox(height: 4),
                                Text(
                                  'Build a complete case study',
                                  style: TextStyle(color: Color(0xD9FFFFFF)),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Project details',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: titleController,
                      autofocus: true,
                      decoration: const InputDecoration(
                        labelText: 'Project title',
                        prefixIcon: Icon(Icons.home_work_outlined),
                        filled: true,
                        fillColor: Color(0xFFF6FAF8),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.all(Radius.circular(16)),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: clientController,
                      decoration: const InputDecoration(
                        labelText: 'Client, area, or location',
                        prefixIcon: Icon(Icons.location_on_outlined),
                        filled: true,
                        fillColor: Color(0xFFF6FAF8),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.all(Radius.circular(16)),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: descriptionController,
                      maxLines: 5,
                      decoration: const InputDecoration(
                        labelText: 'Project description',
                        hintText:
                            'Describe the concept, materials, scope, and outcome',
                        prefixIcon: Icon(Icons.description_outlined),
                        filled: true,
                        fillColor: Color(0xFFF6FAF8),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.all(Radius.circular(16)),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: () {
                          if (titleController.text.trim().isEmpty ||
                              descriptionController.text.trim().isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Project title and description are required.',
                                ),
                              ),
                            );
                            return;
                          }
                          Navigator.pop(sheetContext, (
                            title: titleController.text.trim(),
                            client: clientController.text.trim(),
                            description: descriptionController.text.trim(),
                          ));
                        },
                        icon: const Icon(Icons.photo_library_outlined),
                        label: const Text('Continue to add visual assets'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
    titleController.dispose();
    clientController.dispose();
    descriptionController.dispose();
    return result;
  }

  void _notify(String message) => ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
  );

  @override
  void dispose() {
    _nameController.dispose();
    _studioController.dispose();
    _roleController.dispose();
    _locationController.dispose();
    _bioController.dispose();
    _specialtiesController.dispose();
    _completeRateController.dispose();
    _drawingsRateController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<FabricatorActiveStoryCubit>()..start(),
      child: AnimatedBuilder(
        animation: _store,
        builder: (context, _) => ResponsivePage(
          designWidth: 375,
          designHeight: 812,
          backgroundColor: AppColors.primaryGrEnd,
          statusBarForegroundColor: Colors.white,
          builder: (context, data) {
            final profile = _fabricatorProfileData();
            final pageWidth = MediaQuery.sizeOf(
              context,
            ).width.clamp(1.0, 430.0).toDouble();
            return Scaffold(
              backgroundColor: Colors.transparent,
              body: DecoratedBox(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF55A579), Color(0xFF2F765A)],
                  ),
                ),
                child: Align(
                  alignment: Alignment.topCenter,
                  child: SizedBox(
                    width: pageWidth,
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.only(bottom: 112),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Padding(
                            padding: EdgeInsets.fromLTRB(
                              data.sx(20),
                              data.sy(59),
                              data.sx(20),
                              data.sy(26),
                            ),
                            child: const Text(
                              'Architect Profile',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 28,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -.5,
                              ),
                            ),
                          ),
                          if (_isEditing)
                            _buildFabricatorStyleEditor(context)
                          else ...[
                            Container(
                              margin: const EdgeInsets.symmetric(
                                horizontal: 20,
                              ),
                              decoration: BoxDecoration(
                                color: _profileCardColor,
                                borderRadius: BorderRadius.circular(30),
                                border: Border.all(color: _profileCardBorder),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x260F5138),
                                    blurRadius: 20,
                                    offset: Offset(0, 10),
                                  ),
                                ],
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(30),
                                child: Theme(
                                  data: Theme.of(
                                    context,
                                  ).copyWith(brightness: Brightness.dark),
                                  child: Column(
                                    children: [
                                      _ArchitectCenteredIdentity(
                                        profile: profile,
                                        verified: _store.profileComplete,
                                        onPhotoTap: _pickProfilePhoto,
                                        onEdit: _startEditing,
                                      ),
                                      ProfileDetailsPanel(
                                        profile: profile,
                                        darkCard: true,
                                        firstMetricLabel: 'Portfolio',
                                        secondMetricLabel: 'Designs',
                                        onShare: () => _copyProfileValue(
                                          'Architect profile',
                                          '${_store.profileName} · ${_store.profileRole}',
                                        ),
                                        onLocationTap: () => _copyProfileValue(
                                          'Location',
                                          profile.location,
                                        ),
                                        onPhoneTap: () => _copyProfileValue(
                                          'Phone number',
                                          profile.phone,
                                        ),
                                        onEmailTap: () => _copyProfileValue(
                                          'Email address',
                                          profile.email,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 24),
                            _buildArchitectWorkPanel(context),
                            const SizedBox(height: 18),
                            _ArchitectLogoutCard(onTap: _handleSignOut),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Future<void> _handleSignOut() async {
    if (widget.onSignOut != null) {
      widget.onSignOut!();
      return;
    }
    await FirebaseAuth.instance.signOut();
    await LocalStorageService.instance.setIsLoggedIn(false);
    if (!mounted) return;
    context.go(RouteNames.loginSignupOne);
  }

  ProfileData _fabricatorProfileData() {
    final user = FirebaseAuth.instance.currentUser;
    final name = _store.profileName.trim();
    final role = _store.profileRole.trim();
    final location = _store.profileLocation.trim();
    final bio = _store.profileBio.trim();
    return ProfileData(
      name: name.isEmpty ? 'Architect' : name,
      profession: role.isEmpty ? 'Architect' : role,
      products: '${_store.projects.length}',
      rating: '—',
      totalSales: '${_store.portfolio.length}',
      views: '${_store.designs.length}',
      location: location.isEmpty ? 'Add location' : location,
      phone: user?.phoneNumber?.trim().isNotEmpty == true
          ? user!.phoneNumber!
          : 'Add phone number',
      email: user?.email?.trim().isNotEmpty == true
          ? user!.email!
          : 'Add email address',
      about: bio.isEmpty
          ? 'Add a professional introduction about your architectural practice.'
          : bio,
      profileImageUrl: _store.profilePhotoUrl,
      completionPercentage: _profileCompletion,
    );
  }

  int get _profileCompletion {
    var completed = 0;
    if (_store.profileName.trim().isNotEmpty) completed++;
    if (_store.profileRole.trim().isNotEmpty) completed++;
    if (_store.profileLocation.trim().isNotEmpty) completed++;
    if (_store.profileBio.trim().isNotEmpty) completed++;
    if (_store.profilePhotoUrl.trim().isNotEmpty) completed++;
    if (_store.portfolio.isNotEmpty) completed++;
    if (_store.projects.isNotEmpty) completed++;
    if (_store.designs.isNotEmpty) completed++;
    return ((completed / 8) * 100).round();
  }

  Future<void> _copyProfileValue(String label, String value) async {
    await Clipboard.setData(ClipboardData(text: value));
    _notify('$label copied');
  }

  Widget _buildFabricatorStyleEditor(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(15, 0, 15, 28),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceFor(context),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.borderFor(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Edit architect profile',
            style: TextStyle(
              color: AppColors.textFor(context),
              fontSize: 19,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 14),
          _EditableProfileHero(
            name: _nameController,
            role: _roleController,
            location: _locationController,
          ),
          const SizedBox(height: 14),
          _EditableAboutArchitect(
            bio: _bioController,
            specialties: _specialtiesController,
          ),
          const SizedBox(height: 14),
          _EditableServiceRate(
            title: 'Complete architectural package',
            detail: 'Concept, drawings, 3D views and support',
            controller: _completeRateController,
          ),
          _EditableServiceRate(
            title: 'Architectural drawings',
            detail: 'Plans, elevations, sections and details',
            controller: _drawingsRateController,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _cancelEditing,
                  child: const Text('Cancel'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  onPressed: _saveInlineProfile,
                  icon: const Icon(Icons.check_rounded),
                  label: const Text('Save profile'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildArchitectWorkPanel(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
      decoration: BoxDecoration(
        color: _profileCardColor,
        borderRadius: BorderRadius.circular(30),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33102D24),
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Signature services',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              TextButton(
                onPressed: _startEditing,
                style: TextButton.styleFrom(foregroundColor: Colors.white),
                child: const Text('Edit'),
              ),
            ],
          ),
          _ServiceRate(
            title: 'Complete architectural package',
            detail: 'Concept, drawings, 3D views and support',
            rate: _store.completePackageRate,
            onTap: _startEditing,
            dark: true,
          ),
          _ServiceRate(
            title: 'Architectural drawings',
            detail: 'Plans, elevations, sections and details',
            rate: _store.drawingsRate,
            onTap: _startEditing,
            dark: true,
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Portfolio showcase',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: _importPortfolio,
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Import'),
              ),
            ],
          ),
          if (_store.portfolio.isEmpty)
            const _EmptyBox(
              label: 'No portfolio document imported yet.',
              dark: true,
            )
          else
            for (final item in _store.portfolio)
              _PortfolioTile(item: item, dark: true),
        ],
      ),
    );
  }

  Widget _buildLegacyProfile(BuildContext context) {
    return AnimatedBuilder(
      animation: _store,
      builder: (context, _) {
        return SafeArea(
          child: TweenAnimationBuilder<double>(
            duration: const Duration(milliseconds: 700),
            curve: Curves.easeOutCubic,
            tween: Tween(begin: 0.0, end: 1.0),
            builder: (context, value, child) => Opacity(
              opacity: value,
              child: Transform.translate(
                offset: Offset(0, 22 * (1 - value)),
                child: child,
              ),
            ),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
              children: [
                SizedBox(
                  height: 48,
                  child: Row(
                    children: [
                      const SizedBox(width: 44),
                      const Expanded(
                        child: Text(
                          'Architect Profile',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                            color: _profileText,
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 44,
                        child: _isEditing
                            ? IconButton(
                                onPressed: _saveInlineProfile,
                                icon: const Icon(
                                  Icons.check_rounded,
                                  color: _profileDarkGreen,
                                ),
                                tooltip: 'Save profile',
                              )
                            : IconButton(
                                onPressed: _startEditing,
                                icon: const Icon(
                                  Icons.edit_outlined,
                                  color: _profileDarkGreen,
                                ),
                                tooltip: 'Edit profile',
                              ),
                      ),
                    ],
                  ),
                ),
                if (_isEditing)
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: _cancelEditing,
                      child: const Text('Cancel'),
                    ),
                  ),
                const SizedBox(height: 4),
                Text(
                  '${_store.profileRole}${_store.profileLocation.trim().isEmpty ? '' : ' · ${_store.profileLocation}'}',
                  style: const TextStyle(color: _profileMuted),
                ),
                const SizedBox(height: 18),
                _isEditing
                    ? _EditableProfileHero(
                        name: _nameController,
                        role: _roleController,
                        location: _locationController,
                      )
                    : _ProfileIdentity(
                        store: _store,
                        onPhotoTap: _pickProfilePhoto,
                      ),
                const SizedBox(height: 14),
                _ProfileStats(store: _store),
                const SizedBox(height: 16),
                _isEditing
                    ? _EditableAboutArchitect(
                        bio: _bioController,
                        specialties: _specialtiesController,
                      )
                    : _AboutArchitect(store: _store),
                const SizedBox(height: 18),
                const Text(
                  'Signature services',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: _profileText,
                  ),
                ),
                const SizedBox(height: 10),
                _isEditing
                    ? _EditableServiceRate(
                        title: 'Complete architectural package',
                        detail: 'Concept, drawings, 3D views and support',
                        controller: _completeRateController,
                      )
                    : _ServiceRate(
                        title: 'Complete architectural package',
                        detail: 'Concept, drawings, 3D views and support',
                        rate: _store.completePackageRate,
                        onTap: () async {
                          await _store.setServiceRatesAdded(true);
                          _notify('Complete package rate saved');
                        },
                      ),
                _isEditing
                    ? _EditableServiceRate(
                        title: 'Architectural drawings',
                        detail: 'Plans, elevations, sections and details',
                        controller: _drawingsRateController,
                      )
                    : _ServiceRate(
                        title: 'Architectural drawings',
                        detail: 'Plans, elevations, sections and details',
                        rate: _store.drawingsRate,
                        onTap: () async {
                          await _store.setServiceRatesAdded(true);
                          _notify('Drawing rate saved');
                        },
                      ),
                const SizedBox(height: 22),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.auto_awesome_rounded,
                          color: _profileGreen,
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          'Portfolio showcase',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: _profileText,
                          ),
                        ),
                        const SizedBox(width: 8),
                        _CountPill(count: _store.portfolio.length),
                      ],
                    ),
                    TextButton.icon(
                      onPressed: _importPortfolio,
                      icon: const Icon(Icons.file_upload_outlined, size: 18),
                      label: const Text('Import'),
                    ),
                  ],
                ),
                if (_store.portfolio.isEmpty)
                  const _EmptyBox(
                    label: 'Import completed projects to showcase your work.',
                  ),
                for (final item in _store.portfolio) _PortfolioTile(item: item),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.folder_special_rounded,
                          color: _profileGreen,
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          'Recent projects',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: _profileText,
                          ),
                        ),
                        const SizedBox(width: 8),
                        _CountPill(count: _store.projects.length),
                      ],
                    ),
                    TextButton.icon(
                      onPressed: _addProject,
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Add project'),
                    ),
                  ],
                ),
                if (_store.projects.isEmpty)
                  const _EmptyBox(
                    label:
                        'Keep active and completed projects separate from your portfolio imports.',
                  ),
                for (final item in _store.projects) _ProjectTile(item: item),
                const SizedBox(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.design_services_rounded,
                          color: _profileGreen,
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          'Uploaded designs',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: _profileText,
                          ),
                        ),
                        const SizedBox(width: 8),
                        _CountPill(count: _store.designs.length),
                      ],
                    ),
                    TextButton.icon(
                      onPressed: widget.onUploadDesign ?? _uploadDesign,
                      icon: const Icon(Icons.upload_file_outlined, size: 18),
                      label: const Text('Upload'),
                    ),
                  ],
                ),
                if (_store.designs.isEmpty)
                  const _EmptyBox(
                    label:
                        'Upload elevations, floor plans, renders, and material boards.',
                  ),
                for (final design in _store.designs)
                  ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: Color(0xFFEAF4EF),
                      child: Icon(
                        Icons.design_services_outlined,
                        color: _profileGreen,
                      ),
                    ),
                    title: Text(
                      design.split('/').last,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: const Text(
                      'Synced design asset',
                      style: TextStyle(color: _profileMuted),
                    ),
                    trailing: PopupMenuButton<String>(
                      onSelected: (value) {
                        if (value == 'edit') _editDesign(design);
                        if (value == 'delete') _deleteDesign(design);
                      },
                      itemBuilder: (context) => const [
                        PopupMenuItem(
                          value: 'edit',
                          child: Text('Edit description'),
                        ),
                        PopupMenuItem(
                          value: 'delete',
                          child: Text('Delete design'),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ArchitectCenteredIdentity extends StatelessWidget {
  const _ArchitectCenteredIdentity({
    required this.profile,
    required this.verified,
    required this.onPhotoTap,
    required this.onEdit,
  });

  final ProfileData profile;
  final bool verified;
  final VoidCallback onPhotoTap;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: _profileCardColor,
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 22),
      child: Column(
        children: [
          Center(
            child: ProfileAvatar(
              imageUrl: profile.profileImageUrl,
              initials: profile.initials,
              onTap: onPhotoTap,
              onEdit: onEdit,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            profile.name,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.textFor(context),
              fontSize: 25,
              fontWeight: FontWeight.w800,
              letterSpacing: -.4,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            profile.profession,
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.mutedFor(context), fontSize: 14),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            decoration: BoxDecoration(
              color: verified
                  ? const Color(0xFF3F8062)
                  : const Color(0xFFEAF4EF),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              verified ? 'Verified architect' : 'Profile in progress',
              style: TextStyle(
                color: verified ? Colors.white : _profileDarkGreen,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 18),
          ProfileCompletionCard(
            completionPercentage: profile.completionPercentage,
            onTap: onEdit,
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              StatCard(
                value: profile.products,
                label: 'Projects',
                icon: Icons.architecture_rounded,
                iconColor: _profileGreen,
              ),
              const SizedBox(width: 12),
              StatCard(
                value: profile.rating,
                label: 'Rating',
                icon: Icons.star_rounded,
                iconColor: const Color(0xFFD49A36),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EditableProfileHero extends StatelessWidget {
  const _EditableProfileHero({
    required this.name,
    required this.role,
    required this.location,
  });

  final TextEditingController name;
  final TextEditingController role;
  final TextEditingController location;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: _profileDarkGreen,
      borderRadius: BorderRadius.circular(24),
      boxShadow: const [
        BoxShadow(
          color: Color(0x180F172A),
          blurRadius: 18,
          offset: Offset(0, 8),
        ),
      ],
    ),
    child: Row(
      children: [
        const CircleAvatar(
          radius: 27,
          backgroundColor: Color(0xFFEAF4EF),
          child: Icon(Icons.architecture, color: _profileDarkGreen),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _HeroField(controller: name, label: 'Name'),
              _HeroField(controller: role, label: 'Professional title'),
              _HeroField(controller: location, label: 'Location'),
            ],
          ),
        ),
        const Icon(Icons.edit_rounded, color: Color(0xFFEAF4EF), size: 18),
      ],
    ),
  );
}

class _HeroField extends StatelessWidget {
  const _HeroField({required this.controller, required this.label});
  final TextEditingController controller;
  final String label;

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    style: const TextStyle(
      color: Colors.white,
      fontSize: 13,
      fontWeight: FontWeight.w600,
    ),
    decoration: InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: Color(0xFFD8E9DF), fontSize: 10),
      isDense: true,
      border: InputBorder.none,
      contentPadding: const EdgeInsets.symmetric(vertical: 3),
    ),
  );
}

class _EditableAboutArchitect extends StatelessWidget {
  const _EditableAboutArchitect({required this.bio, required this.specialties});
  final TextEditingController bio;
  final TextEditingController specialties;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: const Color(0xFFEAF4EF),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: const Color(0xFFD6E8DE)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'About the architect',
          style: TextStyle(
            color: _profileText,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),
        _InlineField(label: 'Short bio', controller: bio, maxLines: 3),
        _InlineField(
          label: 'Specialties, separated by commas',
          controller: specialties,
        ),
      ],
    ),
  );
}

class _EditableServiceRate extends StatelessWidget {
  const _EditableServiceRate({
    required this.title,
    required this.detail,
    required this.controller,
  });
  final String title;
  final String detail;
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: const BoxDecoration(
                color: Color(0xFFEAF4EF),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.auto_awesome,
                color: _profileGreen,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: _profileText,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    detail,
                    style: const TextStyle(fontSize: 11, color: _profileMuted),
                  ),
                ],
              ),
            ),
            SizedBox(
              width: 82,
              child: TextField(
                controller: controller,
                textAlign: TextAlign.end,
                style: const TextStyle(
                  color: _profileDarkGreen,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
                decoration: const InputDecoration(
                  isDense: true,
                  border: InputBorder.none,
                  hintText: 'Rs. 0',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InlineField extends StatelessWidget {
  const _InlineField({
    required this.label,
    required this.controller,
    this.maxLines = 1,
  });

  final String label;
  final TextEditingController controller;
  final int maxLines;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: TextField(
      controller: controller,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 11,
        ),
      ),
    ),
  );
}

class _ProfileStats extends StatelessWidget {
  const _ProfileStats({required this.store});
  final ArchitectWorkspaceStore store;

  @override
  Widget build(BuildContext context) {
    final items = [
      ('${store.projects.length + store.portfolio.length}', 'Projects'),
      ('${store.designs.length}', 'Designs'),
      (
        store.profileLocation.trim().isEmpty ? '—' : store.profileLocation,
        'Location',
      ),
    ];
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _profileBorder),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0)
              const SizedBox(
                height: 32,
                child: VerticalDivider(width: 1, color: _profileBorder),
              ),
            Column(
              children: [
                Text(
                  items[i].$1,
                  style: const TextStyle(
                    color: _profileDarkGreen,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  items[i].$2,
                  style: const TextStyle(color: _profileMuted, fontSize: 10),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _ProfileIdentity extends StatelessWidget {
  const _ProfileIdentity({required this.store, required this.onPhotoTap});
  final ArchitectWorkspaceStore store;
  final VoidCallback onPhotoTap;

  @override
  Widget build(BuildContext context) {
    final name = store.profileName.trim().isEmpty
        ? 'Architect'
        : store.profileName;
    final role = store.profileRole.trim().isEmpty
        ? 'Architect'
        : store.profileRole;
    final location = store.profileLocation.trim();
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                GestureDetector(
                  onTap: onPhotoTap,
                  child: CircleAvatar(
                    radius: 34,
                    backgroundColor: const Color(0xFFEAF4EF),
                    backgroundImage: store.profilePhotoUrl.trim().isEmpty
                        ? null
                        : NetworkImage(store.profilePhotoUrl),
                    child: store.profilePhotoUrl.trim().isEmpty
                        ? const Icon(
                            Icons.person_outline,
                            size: 34,
                            color: _profileDarkGreen,
                          )
                        : null,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: _profileText,
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [_profileGreen, _profileDarkGreen],
                          ),
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: Text(
                          role,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: onPhotoTap,
                  icon: const Icon(
                    Icons.edit_outlined,
                    color: _profileDarkGreen,
                  ),
                  tooltip: 'Edit profile photo',
                ),
              ],
            ),
            if (location.isNotEmpty) ...[
              const SizedBox(height: 13),
              Row(
                children: [
                  const Icon(
                    Icons.location_on_outlined,
                    size: 16,
                    color: _profileMuted,
                  ),
                  const SizedBox(width: 7),
                  Text(
                    location,
                    style: const TextStyle(color: _profileMuted, fontSize: 13),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 13),
            Row(
              children: [
                const Icon(
                  Icons.cloud_done_outlined,
                  size: 16,
                  color: _profileGreen,
                ),
                const SizedBox(width: 6),
                Text(
                  store.lastSyncedAt == null
                      ? 'Syncing profile data'
                      : 'Profile synced with Firebase',
                  style: const TextStyle(
                    color: _profileGreen,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AboutArchitect extends StatelessWidget {
  const _AboutArchitect({required this.store});

  final ArchitectWorkspaceStore store;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFEAF4EF),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFD6E8DE)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'About the architect',
                style: TextStyle(
                  color: _profileText,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.75),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text(
                  'Verified',
                  style: TextStyle(
                    color: _profileDarkGreen,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          Text(
            store.profileBio,
            style: TextStyle(color: _profileMuted, height: 1.45, fontSize: 12),
          ),
          const SizedBox(height: 13),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: [
              for (final specialty in store.profileSpecialties.split(','))
                _SoftTag(label: specialty.trim()),
            ],
          ),
        ],
      ),
    );
  }
}

class _SoftTag extends StatelessWidget {
  const _SoftTag({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text(
      label,
      style: const TextStyle(
        color: _profileDarkGreen,
        fontSize: 10,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}

class _PremiumCover extends StatelessWidget {
  const _PremiumCover({required this.store});

  final ArchitectWorkspaceStore store;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 178,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
            color: Color(0x180F172A),
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/onboarding_page_2_hero.png',
            fit: BoxFit.cover,
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x180F172A), Color(0xD91A3F30)],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: const Color(0xFFEAF4EF),
                          width: 3,
                        ),
                      ),
                      child: const Icon(
                        Icons.architecture,
                        color: _profileDarkGreen,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            store.profileName,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          SizedBox(height: 3),
                          Text(
                            '${store.profileRole} · ${store.profileLocation}',
                            style: TextStyle(
                              color: Color(0xFFEAF4EF),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.verified_rounded,
                      color: Color(0xFFEAF4EF),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 7,
                  children: [
                    _ProfileTag(label: 'Residential'),
                    _ProfileTag(label: 'Interior'),
                    _ProfileTag(label: store.profileLocation),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileTag extends StatelessWidget {
  const _ProfileTag({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.28)),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _ServiceRate extends StatelessWidget {
  const _ServiceRate({
    required this.title,
    required this.detail,
    required this.rate,
    required this.onTap,
    this.dark = false,
  });

  final String title;
  final String detail;
  final String rate;
  final VoidCallback onTap;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: dark ? _profileCardColor : null,
      shadowColor: dark ? Colors.black38 : null,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: dark
            ? const BorderSide(color: _profileCardBorder)
            : BorderSide.none,
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: dark ? _profileCardBorder : const Color(0xFFEAF4EF),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.auto_awesome,
                  color: dark ? const Color(0xFF9FD5B7) : _profileGreen,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: dark ? Colors.white : _profileText,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      detail,
                      style: TextStyle(
                        fontSize: 11,
                        color: dark ? const Color(0xFFD8E9DF) : _profileMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    rate,
                    style: TextStyle(
                      color: dark ? const Color(0xFFB5E3C7) : _profileDarkGreen,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    '/ sq. ft.',
                    style: TextStyle(
                      color: dark ? const Color(0xFFB9D1C2) : _profileMuted,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FeaturedDesign extends StatelessWidget {
  const _FeaturedDesign({
    required this.title,
    required this.category,
    required this.image,
  });

  final String title;
  final String category;
  final String image;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x180F172A),
            blurRadius: 12,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(image, fit: BoxFit.cover),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x00000000), Color(0xC9000000)],
              ),
            ),
          ),
          Positioned(
            left: 12,
            right: 12,
            bottom: 12,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  category,
                  style: const TextStyle(
                    color: Color(0xFFEAF4EF),
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PortfolioTile extends StatelessWidget {
  const _PortfolioTile({required this.item, this.dark = false});
  final ArchitectPortfolioItem item;
  final bool dark;

  @override
  Widget build(BuildContext context) => Card(
    color: dark ? _profileCardColor : null,
    shadowColor: dark ? Colors.black38 : null,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: dark
          ? const BorderSide(color: _profileCardBorder)
          : BorderSide.none,
    ),
    child: ListTile(
      leading: CircleAvatar(
        backgroundColor: dark ? _profileCardBorder : const Color(0xFFEAF4EF),
        child: Icon(
          Icons.photo_library_outlined,
          color: dark ? const Color(0xFF9FD5B7) : _profileGreen,
        ),
      ),
      title: Text(
        item.title,
        style: TextStyle(
          fontWeight: FontWeight.w700,
          color: dark ? Colors.white : _profileText,
        ),
      ),
      subtitle: Text(
        item.detail.isEmpty ? 'Imported portfolio project' : item.detail,
        style: TextStyle(color: dark ? const Color(0xFFD8E9DF) : _profileMuted),
      ),
      trailing: Icon(
        Icons.chevron_right,
        color: dark ? const Color(0xFFB9D1C2) : _profileMuted,
      ),
    ),
  );
}

class _ProjectTile extends StatelessWidget {
  const _ProjectTile({required this.item});
  final ArchitectProjectItem item;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: const CircleAvatar(
          backgroundColor: Color(0xFFEAF4EF),
          child: Icon(Icons.architecture, color: _profileGreen),
        ),
        title: Text(
          item.title,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          [
            item.client,
            item.description,
            if (item.assetUrls.isNotEmpty)
              item.assetUrls.length.toString() + ' visual assets',
          ].where((value) => value.trim().isNotEmpty).join(' · '),
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: _profileMuted),
        ),
        trailing: Text(
          item.status,
          style: const TextStyle(
            color: _profileGreen,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _EmptyBox extends StatelessWidget {
  const _EmptyBox({required this.label, this.dark = false});
  final String label;
  final bool dark;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: dark ? _profileCardColor : const Color(0xFFF8FAF9),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: dark ? _profileCardBorder : _profileBorder),
    ),
    child: Text(
      label,
      textAlign: TextAlign.center,
      style: TextStyle(
        color: dark ? const Color(0xFFD8E9DF) : _profileMuted,
        fontSize: 12,
      ),
    ),
  );
}

class _ArchitectLogoutCard extends StatelessWidget {
  const _ArchitectLogoutCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _profileCardColor,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _profileCardBorder),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33102D24),
            blurRadius: 16,
            offset: Offset(0, 7),
          ),
        ],
      ),
      child: OutlinedButton.icon(
        onPressed: onTap,
        icon: const Icon(Icons.logout_rounded, size: 19),
        label: const Text('Log out'),
        style: OutlinedButton.styleFrom(
          foregroundColor: Colors.white,
          side: const BorderSide(color: Color(0x66F4B4B4)),
          minimumSize: const Size.fromHeight(48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

class _CountPill extends StatelessWidget {
  const _CountPill({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: _profileGreen.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        count.toString(),
        style: const TextStyle(
          color: _profileDarkGreen,
          fontSize: 11,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}
