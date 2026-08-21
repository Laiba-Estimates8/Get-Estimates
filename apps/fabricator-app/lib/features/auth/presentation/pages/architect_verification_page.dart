import 'package:app/core/router/app_router.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/architect_workspace/data/architect_workspace_store.dart';
import 'package:app/features/auth/data/repositories/architect_verification_repository.dart';
import 'package:image_picker/image_picker.dart';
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
  final _experience = TextEditingController();
  final _registration = TextEditingController();
  final _phone = TextEditingController();
  XFile? _credentialDocument;
  final ImagePicker _imagePicker = ImagePicker();
  bool _isSubmitting = false;

  @override
  void dispose() {
    for (final controller in [
      _name,
      _experience,
      _registration,
      _phone,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _complete() async {
    if (_isSubmitting) return;
    final formIsValid = _formKey.currentState?.validate() ?? false;
    final credentialDocument = _credentialDocument;
    if (!formIsValid || credentialDocument == null) {
      final missing = <String>[];
      if (_name.text.trim().isEmpty) missing.add('full name');
      if (_registration.text.trim().isEmpty) {
        missing.add('registration number');
      }
      if (_experience.text.trim().isEmpty) missing.add('experience');
      if (_phone.text.trim().isEmpty) missing.add('contact phone');
      if (credentialDocument == null) missing.add('verification document');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(
            missing.isEmpty
                ? 'Please review the highlighted fields.'
                : 'Please complete: ${missing.join(', ')}.',
          ),
        ),
      );
      return;
    }
    setState(() => _isSubmitting = true);
    try {
      await ArchitectVerificationRepository.instance.submit(
        fullName: _name.text,
        studioName: '',
        registrationNumber: _registration.text,
        qualification: '',
        experience: _experience.text,
        location: '',
        phone: _phone.text,
        credentialDocument: credentialDocument,
      );
      final workspace = ArchitectWorkspaceStore.instance;
      await workspace.updateProfile(
        name: _name.text,
        studio: _name.text,
        role: 'Architect & Interior Designer',
        location: '',
        bio: '${_experience.text} experience',
        specialties: '',
        completeRate: '',
        drawingsRate: '',
      );
      await workspace.setProfileComplete(true);
      await Future<void>.delayed(const Duration(milliseconds: 350));
      if (!mounted) return;
      context.goNamed(AppRouter.architectApprovalPending);
    } catch (error, stackTrace) {
      debugPrint('Architect KYC submission failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Submission failed'),
          content: Text(
            'We could not submit your Architect verification.\n\n$error',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Close'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Try again'),
            ),
          ],
        ),
      );
    }
  }

  Future<void> _pickCredential() async {
    if (_isSubmitting) return;
    try {
      // Use the app's stable gallery picker instead of the file_selector
      // Android activity, which can terminate the Flutter process on some
      // device document providers. Credential images are accepted by the
      // Firebase Storage rule and are sufficient for KYC review.
      final file = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 90,
        maxWidth: 2400,
        maxHeight: 2400,
      );
      if (file != null && mounted) {
        setState(() => _credentialDocument = file);
      }
    } catch (error, stackTrace) {
      debugPrint('Architect document picker failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('Could not open the document picker: $error'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = AppColors.textFor(context);
    final muted = AppColors.mutedFor(context);
    final surface = AppColors.surfaceFor(context);
    return Scaffold(
      backgroundColor: AppColors.pageBackground(context),
      appBar: AppBar(
        title: Transform.translate(
          offset: const Offset(0, 10),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                'Architect verification',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
              ),
              Text(
                'Create your trusted professional profile',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        foregroundColor: title,
        elevation: 0,
      ),
      body: Form(
        key: _formKey,
        child: Stack(
          children: [
            Positioned(
              top: -100,
              right: -80,
              child: Container(
                width: 130,
                height: 130,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.primaryGrEnd.withValues(alpha: 0.08),
                ),
              ),
            ),
            ListView(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 34),
              children: [
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 15, 16, 16),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xFF17382D),
                        Color(0xFF2D6950),
                        Color(0xFF4C8F70),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.18),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primaryGrEnd.withValues(alpha: 0.24),
                        blurRadius: 24,
                        offset: const Offset(0, 12),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(7),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Image.asset(
                              'assets/images/role_architect_3d.png',
                              width: 40,
                              height: 40,
                              fit: BoxFit.contain,
                              errorBuilder: (context, error, stackTrace) =>
                                  const Icon(
                                    Icons.architecture_rounded,
                                    color: Colors.white,
                                    size: 26,
                                  ),
                            ),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Text(
                              'STEP 1 OF 2',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Present your practice\nwith confidence.',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          height: 1.05,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Complete your professional details to begin your verification journey.',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.82),
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: const LinearProgressIndicator(
                          value: 0.5,
                          minHeight: 7,
                          backgroundColor: Color(0x44FFFFFF),
                          valueColor: AlwaysStoppedAnimation<Color>(
                            Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Professional information',
                  style: TextStyle(
                    color: title,
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'Tell us about your practice and professional background.',
                  style: TextStyle(color: muted, height: 1.35),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.fromLTRB(14, 18, 14, 6),
                  decoration: BoxDecoration(
                    color: surface.withValues(alpha: 0.72),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: AppColors.borderFor(context)),
                  ),
                  child: Column(
                    children: [
                      _Field(
                        controller: _name,
                        label: 'Full name or studio name',
                        hint: 'e.g. Ayesha Khan Studio',
                      ),
                      _Field(
                        controller: _registration,
                        label: 'Professional registration number',
                        hint: 'e.g. PCATP / council registration',
                      ),
                      _Field(
                        controller: _experience,
                        label: 'Years of experience',
                        hint: 'e.g. 8 years',
                        keyboardType: TextInputType.number,
                      ),
                      _Field(
                        controller: _phone,
                        label: 'Contact phone number',
                        hint: 'Your verified business contact',
                        keyboardType: TextInputType.phone,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                Text(
                  'Verification document',
                  style: TextStyle(
                    color: title,
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'Upload one clear document for our review team.',
                  style: TextStyle(color: muted, height: 1.35),
                ),
                const SizedBox(height: 14),
                InkWell(
                  onTap: _isSubmitting ? null : _pickCredential,
                  borderRadius: BorderRadius.circular(22),
                  child: Ink(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: _credentialDocument == null
                          ? surface
                          : const Color(0xFFEAF4EF),
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                        color: _credentialDocument == null
                            ? AppColors.borderFor(context)
                            : AppColors.primaryGrEnd,
                        width: _credentialDocument == null ? 1 : 1.5,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(13),
                          decoration: BoxDecoration(
                            color: _credentialDocument == null
                                ? AppColors.elevatedSurfaceFor(context)
                                : Colors.white,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            _credentialDocument == null
                                ? Icons.cloud_upload_outlined
                                : Icons.verified_rounded,
                            color: AppColors.primaryGrEnd,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _credentialDocument?.name ??
                                    'Upload registration / ID proof',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: title,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _credentialDocument == null
                                    ? 'PDF, JPG, or PNG · Tap to browse'
                                    : 'Ready for secure KYC upload',
                                style: TextStyle(color: muted, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.arrow_forward_ios_rounded,
                          size: 15,
                          color: muted,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  height: 58,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: AppColors.primaryGrGradient,
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primaryGrEnd.withValues(alpha: 0.25),
                          blurRadius: 18,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: ElevatedButton(
                      onPressed: _isSubmitting ? null : _complete,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                      child: _isSubmitting
                          ? const SizedBox(
                              width: 21,
                              height: 21,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  'Submit for verification',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 15,
                                  ),
                                ),
                                SizedBox(width: 10),
                                Icon(Icons.arrow_forward_rounded, size: 20),
                              ],
                            ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Center(
                  child: Text(
                    'Your information is encrypted and reviewed securely.',
                    style: TextStyle(color: muted, fontSize: 11),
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
        prefixIcon: Icon(
          _iconForLabel(label),
          size: 20,
          color: AppColors.primaryGrEnd,
        ),
        labelText: label,
        hintText: hint,
        filled: true,
        fillColor: AppColors.pageBackground(context).withValues(alpha: 0.72),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 17,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: AppColors.borderFor(context)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: AppColors.borderFor(context)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: AppColors.primaryGrEnd, width: 1.5),
        ),
      ),
    ),
  );

  static IconData _iconForLabel(String label) {
    final value = label.toLowerCase();
    if (value.contains('name')) return Icons.person_outline_rounded;
    if (value.contains('studio') || value.contains('firm')) {
      return Icons.business_outlined;
    }
    if (value.contains('registration')) return Icons.verified_outlined;
    if (value.contains('qualification')) return Icons.school_outlined;
    if (value.contains('experience')) return Icons.workspace_premium_outlined;
    if (value.contains('location')) return Icons.location_on_outlined;
    return Icons.phone_outlined;
  }
}
