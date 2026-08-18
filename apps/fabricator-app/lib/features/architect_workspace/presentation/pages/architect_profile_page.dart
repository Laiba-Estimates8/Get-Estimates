import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'package:app/features/architect_workspace/data/architect_workspace_store.dart';

const _profileGreen = Color(0xFF4F9672);
const _profileDarkGreen = Color(0xFF3F7F62);
const _profileText = Color(0xFF16222A);
const _profileMuted = Color(0xFF5F7380);
const _profileBorder = Color(0xFFDCE7EE);

class ArchitectProfilePage extends StatefulWidget {
  const ArchitectProfilePage({super.key});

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
    final image = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (image == null || !mounted) return;
    final details = await _showProjectDialog(defaultImagePath: image.path);
    if (details == null) return;
    await _store.savePortfolio(details);
    _notify('Portfolio project imported and synced');
  }

  Future<void> _addProject() async {
    final project = await _showProjectDialog();
    if (project == null) return;
    await _store.saveProject(
      ArchitectProjectItem(
        title: project.title,
        client: project.detail,
        status: 'Planning',
      ),
    );
    _notify('Project added separately and synced');
  }

  Future<void> _uploadDesign() async {
    final image = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (image == null) return;
    await _store.saveDesign(image.path);
    _notify('Design uploaded and synced');
  }

  Future<ArchitectPortfolioItem?> _showProjectDialog({
    String? defaultImagePath,
  }) async {
    final titleController = TextEditingController();
    final detailController = TextEditingController();
    final result = await showDialog<ArchitectPortfolioItem>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add portfolio project'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleController,
              decoration: const InputDecoration(labelText: 'Project name'),
            ),
            TextField(
              controller: detailController,
              decoration: const InputDecoration(
                labelText: 'Type · area · location',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(
              context,
              ArchitectPortfolioItem(
                title: titleController.text.trim().isEmpty
                    ? 'Untitled project'
                    : titleController.text.trim(),
                detail: detailController.text.trim(),
                imagePath: defaultImagePath,
              ),
            ),
            child: const Text('Save project'),
          ),
        ],
      ),
    );
    titleController.dispose();
    detailController.dispose();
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
    return AnimatedBuilder(
      animation: _store,
      builder: (context, _) {
        return SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
            children: [
              Stack(
                alignment: Alignment.center,
                children: [
                  const Text(
                    'Architect Profile',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                      color: _profileText,
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: _isEditing
                        ? Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              TextButton(
                                onPressed: _cancelEditing,
                                child: const Text('Cancel'),
                              ),
                              IconButton(
                                onPressed: _saveInlineProfile,
                                icon: const Icon(
                                  Icons.check_rounded,
                                  color: _profileDarkGreen,
                                ),
                                tooltip: 'Save profile',
                              ),
                            ],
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
              const SizedBox(height: 2),
              const Text(
                'A considered space for your work, style, and expertise.',
                style: TextStyle(color: _profileMuted),
              ),
              const SizedBox(height: 18),
              _isEditing
                  ? _EditableProfileHero(
                      name: _nameController,
                      studio: _studioController,
                      role: _roleController,
                      location: _locationController,
                    )
                  : _PremiumCover(store: _store),
              const SizedBox(height: 14),
              const _ProfileStats(),
              const SizedBox(height: 16),
              _isEditing
                  ? _EditableAboutArchitect(
                      bio: _bioController,
                      specialties: _specialtiesController,
                    )
                  : _AboutArchitect(store: _store),
              const SizedBox(height: 18),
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
                  const Text(
                    'Portfolio showcase',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: _profileText,
                    ),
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
                  const Text(
                    'Recent projects',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: _profileText,
                    ),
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
              const SizedBox(height: 12),
              const Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Design inspiration',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: _profileText,
                    ),
                  ),
                  Text(
                    'Curated showcase',
                    style: TextStyle(
                      color: _profileGreen,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              const SizedBox(
                height: 188,
                child: Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: _FeaturedDesign(
                        title: 'Modern elevation',
                        category: 'Residential',
                        image: 'assets/images/onboarding_page_2_hero.png',
                      ),
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: _FeaturedDesign(
                        title: 'Interior study',
                        category: 'Interior',
                        image: 'assets/images/onboarding_page_3_hero.png',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Uploaded designs',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: _profileText,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _uploadDesign,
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
                ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: _store.isSyncing ? null : () => _store.syncNow(),
                icon: _store.isSyncing
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.sync),
                label: Text(
                  _store.isSyncing ? 'Syncing...' : 'Sync workspace now',
                ),
              ),
              if (_store.lastSyncedAt != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    'Last synced locally: ${_store.lastSyncedAt!.toLocal()}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 11, color: _profileMuted),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _EditableProfileHero extends StatelessWidget {
  const _EditableProfileHero({
    required this.name,
    required this.studio,
    required this.role,
    required this.location,
  });

  final TextEditingController name;
  final TextEditingController studio;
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
              _HeroField(controller: studio, label: 'Firm or practice name'),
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
  const _ProfileStats();

  @override
  Widget build(BuildContext context) {
    const items = [
      ('8+', 'Years'),
      ('96', 'Projects'),
      ('120+', 'Clients'),
      ('4.9', 'Rating'),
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
  });

  final String title;
  final String detail;
  final String rate;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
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
                      style: const TextStyle(
                        fontSize: 11,
                        color: _profileMuted,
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
                    style: const TextStyle(
                      color: _profileDarkGreen,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const Text(
                    '/ sq. ft.',
                    style: TextStyle(color: _profileMuted, fontSize: 10),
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
  const _PortfolioTile({required this.item});
  final ArchitectPortfolioItem item;

  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      leading: const CircleAvatar(
        backgroundColor: Color(0xFFEAF4EF),
        child: Icon(Icons.photo_library_outlined, color: _profileGreen),
      ),
      title: Text(
        item.title,
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
      subtitle: Text(
        item.detail.isEmpty ? 'Imported portfolio project' : item.detail,
        style: const TextStyle(color: _profileMuted),
      ),
      trailing: const Icon(Icons.chevron_right, color: _profileMuted),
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
          item.client,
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
  const _EmptyBox({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: const Color(0xFFF8FAF9),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: _profileBorder),
    ),
    child: Text(
      label,
      textAlign: TextAlign.center,
      style: const TextStyle(color: _profileMuted, fontSize: 12),
    ),
  );
}
