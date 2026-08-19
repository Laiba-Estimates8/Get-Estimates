import 'package:app/core/router/app_router.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/architect_workspace/data/architect_workspace_store.dart';
import 'package:app/features/auth/data/repositories/architect_verification_repository.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class ArchitectVerificationPage extends StatefulWidget {
  const ArchitectVerificationPage({super.key});

  @override
  State<ArchitectVerificationPage> createState() =>
      _ArchitectVerificationPageState();
}

class _ArchitectVerificationPageState extends State<ArchitectVerificationPage> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _qualification = TextEditingController();
  final _experience = TextEditingController();
  final _location = TextEditingController();
  final _specialties = TextEditingController();
  final _rate = TextEditingController();
  final _studio = TextEditingController();
  final _registration = TextEditingController();
  final _phone = TextEditingController();
  XFile? _credentialDocument;
  bool _portfolioAdded = false;
  bool _projectsAdded = false;
  bool _designsAdded = false;
  bool _isSubmitting = false;

  @override
  void dispose() {
    for (final controller in [
      _name,
      _qualification,
      _experience,
      _location,
      _specialties,
      _rate,
      _studio,
      _registration,
      _phone,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _complete() async {
    if (!(_formKey.currentState?.validate() ?? false) ||
        !_portfolioAdded ||
        !_projectsAdded ||
        !_designsAdded ||
        _credentialDocument == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Complete every architecture requirement to continue.'),
        ),
      );
      return;
    }
    setState(() => _isSubmitting = true);
    try {
      await ArchitectVerificationRepository.instance.submit(
        fullName: _name.text,
        studioName: _studio.text,
        registrationNumber: _registration.text,
        qualification: _qualification.text,
        experience: _experience.text,
        location: _location.text,
        phone: _phone.text,
        credentialDocument: _credentialDocument!,
      );
      final workspace = ArchitectWorkspaceStore.instance;
      await workspace.updateProfile(
        name: _name.text,
        studio: _name.text,
        role: 'Architect & Interior Designer',
        location: _location.text,
        bio: '${_qualification.text} · ${_experience.text} experience',
        specialties: _specialties.text,
        completeRate: _rate.text,
        drawingsRate: _rate.text,
      );
      await workspace.setProfileComplete(true);
      await workspace.setServiceRatesAdded(true);
      await Future<void>.delayed(const Duration(milliseconds: 350));
      if (!mounted) return;
      context.goNamed(AppRouter.architectApprovalPending);
    } catch (error) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('KYC submission failed: $error')));
    }
  }

  Future<void> _pickCredential() async {
    final files = await openFiles(
      acceptedTypeGroups: [
        XTypeGroup(
          label: 'Architect credentials',
          extensions: ['pdf', 'jpg', 'jpeg', 'png'],
        ),
      ],
    );
    if (files.isNotEmpty && mounted) {
      setState(() => _credentialDocument = files.first);
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = AppColors.textFor(context);
    final muted = AppColors.mutedFor(context);
    return Scaffold(
      backgroundColor: AppColors.pageBackground(context),
      appBar: AppBar(
        title: const Text('Architect verification'),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        foregroundColor: title,
        elevation: 0,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: AppColors.primaryGrGradient,
                borderRadius: BorderRadius.circular(24),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.architecture, color: Colors.white, size: 30),
                  SizedBox(height: 14),
                  Text(
                    'Build a trusted design profile',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Share your qualifications, work, and pricing so homeowners can confidently contact you.',
                    style: TextStyle(color: Color(0xFFEAF4EF), height: 1.4),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Professional information',
              style: TextStyle(
                color: title,
                fontSize: 19,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 12),
            _Field(
              controller: _name,
              label: 'Full name or studio name',
              hint: 'e.g. Ayesha Khan Studio',
            ),
            _Field(
              controller: _studio,
              label: 'Studio or firm name',
              hint: 'e.g. Ayesha Khan Studio',
            ),
            _Field(
              controller: _registration,
              label: 'Professional registration number',
              hint: 'e.g. PCATP / council registration',
            ),
            _Field(
              controller: _qualification,
              label: 'Qualification and registration',
              hint: 'e.g. B.Arch · PCATP registered',
            ),
            _Field(
              controller: _experience,
              label: 'Years of experience',
              hint: 'e.g. 8 years',
              keyboardType: TextInputType.number,
            ),
            _Field(
              controller: _location,
              label: 'Practice location',
              hint: 'City or service area',
            ),
            _Field(
              controller: _phone,
              label: 'Contact phone number',
              hint: 'Your verified business contact',
              keyboardType: TextInputType.phone,
            ),
            Card(
              child: ListTile(
                onTap: _isSubmitting ? null : _pickCredential,
                leading: const Icon(Icons.badge_outlined),
                title: Text(
                  _credentialDocument?.name ??
                      'Upload registration / identity proof',
                ),
                subtitle: Text(
                  _credentialDocument == null
                      ? 'PDF, JPG, or PNG required for KYC'
                      : 'Document selected for secure upload',
                ),
                trailing: Icon(
                  _credentialDocument == null
                      ? Icons.upload_file
                      : Icons.check_circle,
                  color: AppColors.primaryGrEnd,
                ),
              ),
            ),
            _Field(
              controller: _specialties,
              label: 'Specialties',
              hint: 'Residential, interiors, 3D visualization',
            ),
            const SizedBox(height: 16),
            Text(
              'Required profile proof',
              style: TextStyle(
                color: title,
                fontSize: 19,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'These items help homeowners understand your experience before sending an inquiry.',
              style: TextStyle(color: muted, height: 1.35),
            ),
            const SizedBox(height: 12),
            _Requirement(
              icon: Icons.collections_bookmark_outlined,
              title: 'Portfolio projects',
              detail: 'Import your strongest completed work',
              complete: _portfolioAdded,
              onTap: () => setState(() => _portfolioAdded = true),
            ),
            _Requirement(
              icon: Icons.folder_special_outlined,
              title: 'Recent projects',
              detail: 'Add current or recently delivered projects',
              complete: _projectsAdded,
              onTap: () => setState(() => _projectsAdded = true),
            ),
            _Requirement(
              icon: Icons.draw_outlined,
              title: 'Original designs',
              detail: 'Upload plans, elevations, or renders',
              complete: _designsAdded,
              onTap: () => setState(() => _designsAdded = true),
            ),
            const SizedBox(height: 16),
            Text(
              'Service pricing',
              style: TextStyle(
                color: title,
                fontSize: 19,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 12),
            _Field(
              controller: _rate,
              label: 'Starting rate per sq. ft.',
              hint: 'e.g. Rs. 100',
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 18),
            SizedBox(
              height: 54,
              child: ElevatedButton(
                onPressed: _isSubmitting ? null : _complete,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryGrEnd,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: _isSubmitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text(
                        'Complete architect profile',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.controller,
    required this.label,
    required this.hint,
    this.keyboardType,
  });
  final TextEditingController controller;
  final String label;
  final String hint;
  final TextInputType? keyboardType;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      validator: (value) =>
          value == null || value.trim().isEmpty ? 'Required' : null,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        filled: true,
        fillColor: AppColors.surfaceFor(context),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: AppColors.borderFor(context)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: AppColors.borderFor(context)),
        ),
      ),
    ),
  );
}

class _Requirement extends StatelessWidget {
  const _Requirement({
    required this.icon,
    required this.title,
    required this.detail,
    required this.complete,
    required this.onTap,
  });
  final IconData icon;
  final String title;
  final String detail;
  final bool complete;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
      leading: CircleAvatar(
        backgroundColor: complete
            ? const Color(0xFFEAF4EF)
            : AppColors.elevatedSurfaceFor(context),
        child: Icon(
          complete ? Icons.check : icon,
          color: AppColors.primaryGrEnd,
        ),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text(complete ? 'Added to your architect profile' : detail),
      trailing: Icon(
        complete ? Icons.verified_rounded : Icons.chevron_right,
        color: AppColors.primaryGrEnd,
      ),
    ),
  );
}
