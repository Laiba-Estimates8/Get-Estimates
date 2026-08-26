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
    for (final controller in [_name, _experience, _registration, _phone]) {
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
      context.goNamed(
        AppRouter.architectWorkspace,
        extra: const <String, dynamic>{'showApprovalPendingDialog': true},
      );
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
        title: const Text(
          'Architect Verification',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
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
                Text(
                  'Complete this form to get verified and manage Architect projects',
                  style: TextStyle(color: muted, fontSize: 12, height: 1.4),
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
                  decoration: BoxDecoration(
                    color: surface,
                    borderRadius: BorderRadius.circular(18),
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
                      const SizedBox(height: 2),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Upload registration documents *',
                          style: TextStyle(
                            color: title,
                            fontWeight: FontWeight.w600,
                            fontSize: 11,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      _ArchitectDocumentUpload(
                        file: _credentialDocument,
                        isSubmitting: _isSubmitting,
                        onTap: _pickCredential,
                      ),
                    ],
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

class _ArchitectDocumentUpload extends StatelessWidget {
  const _ArchitectDocumentUpload({
    required this.file,
    required this.isSubmitting,
    required this.onTap,
  });

  final XFile? file;
  final bool isSubmitting;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: isSubmitting ? null : onTap,
    borderRadius: BorderRadius.circular(14),
    child: Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 22),
      decoration: BoxDecoration(
        color: const Color(0xFFF6FBF8),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderFor(context)),
      ),
      child: Column(
        children: [
          Icon(
            file == null ? Icons.file_upload_outlined : Icons.task_alt_rounded,
            color: AppColors.primaryGrStart,
            size: 28,
          ),
          const SizedBox(height: 8),
          Text(
            file == null ? 'Click to upload' : file!.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: AppColors.textFor(context),
              fontWeight: FontWeight.w500,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            file == null ? 'JPG or PNG' : 'Ready for verification',
            style: TextStyle(
              color: file == null
                  ? AppColors.mutedFor(context)
                  : AppColors.primaryGrStart,
              fontSize: 11,
            ),
          ),
        ],
      ),
    ),
  );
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
    padding: const EdgeInsets.only(bottom: 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$label *',
          style: TextStyle(
            color: AppColors.textFor(context),
            fontWeight: FontWeight.w600,
            fontSize: 11,
          ),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          validator: (value) =>
              value == null || value.trim().isEmpty ? 'Required' : null,
          decoration: InputDecoration(
            isDense: true,
            hintText: hint,
            filled: true,
            fillColor: AppColors.isDark(context)
                ? AppColors.darkSurface.withValues(alpha: .92)
                : Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 13,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: AppColors.borderFor(context)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: AppColors.borderFor(context)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: AppColors.primaryGrEnd, width: 1.2),
            ),
          ),
        ),
      ],
    ),
  );
}
