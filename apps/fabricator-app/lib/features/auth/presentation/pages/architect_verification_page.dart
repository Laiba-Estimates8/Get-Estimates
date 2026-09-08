import 'package:app/core/logging/fabricator_logger.dart';
import 'package:app/core/router/app_router.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/architect_workspace/data/architect_workspace_store.dart';
import 'package:app/features/auth/data/repositories/architect_verification_repository.dart';
import 'package:app/features/auth/presentation/widgets/fabricator_approval_pending_sheet.dart';
import 'package:app/shared/widgets/responsive_page.dart';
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
  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _experience = TextEditingController();
  final _registration = TextEditingController();
  final _phone = TextEditingController();
  XFile? _credentialDocument;
  final ImagePicker _imagePicker = ImagePicker();
  bool _isSubmitting = false;
  late final Future<String?> _statusFuture;

  @override
  void initState() {
    super.initState();
    _statusFuture = ArchitectVerificationRepository.instance.currentStatus();
  }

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
        role: 'Designer',
        location: '',
        bio: '${_experience.text} experience',
        specialties: '',
        completeRate: '',
        drawingsRate: '',
      );
      await workspace.setProfileComplete(true);
      await Future<void>.delayed(const Duration(milliseconds: 350));
      if (!mounted) return;
      await FabricatorApprovalPendingSheet.show(context, roleLabel: 'Designer');
      if (!mounted) return;
      context.goNamed(AppRouter.architectWorkspace);
    } catch (error, stackTrace) {
      FabricatorLogger.error(
        'architect_kyc_submission_failed',
        const <String, Object?>{
          'feature': 'auth',
          'route': 'architect_verification',
        },
        error: error,
        stackTrace: stackTrace,
      );
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Submission failed'),
          content: Text(
            'We could not submit your Designer verification. Please try again.',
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
      FabricatorLogger.error(
        'architect_credential_picker_failed',
        const <String, Object?>{
          'feature': 'auth',
          'route': 'architect_verification',
        },
        error: error,
        stackTrace: stackTrace,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: const Text('Could not open the document picker. Try again.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String?>(
      future: _statusFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Scaffold(
            backgroundColor: AppColors.pageBackground(context),
            body: const Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.data == 'approved') {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) context.goNamed(AppRouter.architectWorkspace);
          });
          return Scaffold(
            backgroundColor: AppColors.pageBackground(context),
            body: const Center(child: CircularProgressIndicator()),
          );
        }
        return _buildVerificationForm(context);
      },
    );
  }

  Widget _buildVerificationForm(BuildContext context) {
    return ResponsivePage(
      designWidth: _designWidth,
      designHeight: _designHeight,
      backgroundColor: AppColors.isDark(context)
          ? AppColors.darkBackground
          : const Color(0xFFF4F7F5),
      statusBarForegroundColor: Colors.black,
      builder: (context, data) {
        final title = AppColors.textFor(context);
        final muted = AppColors.mutedFor(context);
        final surface = AppColors.surfaceFor(context);
        final border = AppColors.borderFor(context);
        return Form(
          key: _formKey,
          child: Column(
            children: [
              SafeArea(
                bottom: false,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    data.sx(18),
                    data.sy(18),
                    data.sx(18),
                    data.sy(10),
                  ),
                  child: Row(
                    children: [
                      InkWell(
                        onTap: () =>
                            context.goNamed(AppRouter.architectWorkspace),
                        borderRadius: BorderRadius.circular(data.sr(18)),
                        child: Container(
                          width: data.sr(28),
                          height: data.sr(28),
                          decoration: BoxDecoration(
                            color: surface,
                            shape: BoxShape.circle,
                            border: Border.all(color: border),
                          ),
                          child: Icon(
                            Icons.arrow_back_rounded,
                            size: data.sr(16),
                            color: const Color(0xFF394150),
                          ),
                        ),
                      ),
                      SizedBox(width: data.sx(12)),
                      Expanded(
                        child: Center(
                          child: Text(
                            'Designer Verification',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: title,
                              fontWeight: FontWeight.w700,
                              fontSize: data.sp(20).clamp(18.0, 20.0),
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: data.sx(40)),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  physics: const ClampingScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(
                    data.sx(16),
                    data.sy(10),
                    data.sx(16),
                    data.sy(24) + data.bottomOffset,
                  ),
                  child: Column(
                    children: [
                      Container(
                        padding: EdgeInsets.fromLTRB(
                          data.sx(16),
                          data.sy(18),
                          data.sx(16),
                          data.sy(16),
                        ),
                        decoration: BoxDecoration(
                          color: surface,
                          borderRadius: BorderRadius.circular(data.sr(18)),
                          border: Border.all(color: border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Complete this form to get verified and manage Designer projects',
                              style: TextStyle(
                                color: muted,
                                fontSize: data.sp(12).clamp(11.0, 12.0),
                                height: 1.4,
                              ),
                            ),
                            SizedBox(height: data.sy(18)),
                            _Field(
                              data: data,
                              controller: _name,
                              label: 'Full name or studio name',
                              hint: 'e.g. Ayesha Khan Studio',
                            ),
                            SizedBox(height: data.sy(14)),
                            _Field(
                              data: data,
                              controller: _registration,
                              label: 'Professional registration number',
                              hint: 'e.g. PCATP / council registration',
                            ),
                            SizedBox(height: data.sy(14)),
                            _Field(
                              data: data,
                              controller: _experience,
                              label: 'Years of experience',
                              hint: 'e.g. 8 years',
                              keyboardType: TextInputType.number,
                            ),
                            SizedBox(height: data.sy(14)),
                            _Field(
                              data: data,
                              controller: _phone,
                              label: 'Contact phone number',
                              hint: 'Your verified business contact',
                              keyboardType: TextInputType.phone,
                            ),
                            SizedBox(height: data.sy(14)),
                            Text(
                              'Upload registration documents *',
                              style: TextStyle(
                                color: title,
                                fontWeight: FontWeight.w600,
                                fontSize: data.sp(11).clamp(10.0, 11.5),
                              ),
                            ),
                            SizedBox(height: data.sy(6)),
                            _ArchitectDocumentUpload(
                              data: data,
                              file: _credentialDocument,
                              isSubmitting: _isSubmitting,
                              onTap: _pickCredential,
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: data.sy(16)),
                      SizedBox(
                        width: double.infinity,
                        height: data.sy(48).clamp(44.0, 50.0),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: AppColors.primaryGrGradient,
                            borderRadius: BorderRadius.circular(data.sr(10)),
                          ),
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              onTap: _isSubmitting ? null : _complete,
                              borderRadius: BorderRadius.circular(data.sr(10)),
                              child: Center(
                                child: _isSubmitting
                                    ? const SizedBox(
                                        width: 21,
                                        height: 21,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : Text(
                                        'Submit for verification',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w600,
                                          fontSize: data
                                              .sp(14)
                                              .clamp(13.0, 14.0),
                                        ),
                                      ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      SizedBox(height: data.sy(10)),
                      Text(
                        'Your information is encrypted and reviewed securely.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: muted,
                          fontSize: data.sp(11).clamp(10.0, 11.0),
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
    );
  }
}

class _ArchitectDocumentUpload extends StatelessWidget {
  const _ArchitectDocumentUpload({
    required this.data,
    required this.file,
    required this.isSubmitting,
    required this.onTap,
  });

  final ResponsivePageData data;
  final XFile? file;
  final bool isSubmitting;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: isSubmitting ? null : onTap,
    borderRadius: BorderRadius.circular(data.sr(14)),
    child: Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: data.sx(16),
        vertical: data.sy(22),
      ),
      decoration: BoxDecoration(
        color: const Color(0xFFF6FBF8),
        borderRadius: BorderRadius.circular(data.sr(14)),
        border: Border.all(color: AppColors.borderFor(context)),
      ),
      child: Column(
        children: [
          Icon(
            file == null ? Icons.file_upload_outlined : Icons.task_alt_rounded,
            color: AppColors.primaryGrStart,
            size: data.sr(28),
          ),
          SizedBox(height: data.sy(8)),
          Text(
            file == null ? 'Click to upload' : file!.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: AppColors.textFor(context),
              fontWeight: FontWeight.w500,
              fontSize: data.sp(13).clamp(12.0, 13.0),
            ),
          ),
          SizedBox(height: data.sy(4)),
          Text(
            file == null ? 'JPG or PNG' : 'Ready for verification',
            style: TextStyle(
              color: file == null
                  ? AppColors.mutedFor(context)
                  : AppColors.primaryGrStart,
              fontSize: data.sp(11).clamp(10.0, 11.0),
            ),
          ),
        ],
      ),
    ),
  );
}

class _Field extends StatelessWidget {
  const _Field({
    required this.data,
    required this.controller,
    required this.label,
    required this.hint,
    this.keyboardType,
  });
  final ResponsivePageData data;
  final TextEditingController controller;
  final String label;
  final String hint;
  final TextInputType? keyboardType;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        '$label *',
        style: TextStyle(
          color: AppColors.textFor(context),
          fontWeight: FontWeight.w600,
          fontSize: data.sp(11).clamp(10.0, 11.5),
        ),
      ),
      SizedBox(height: data.sy(6)),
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
          contentPadding: EdgeInsets.symmetric(
            horizontal: data.sx(14),
            vertical: data.sy(13),
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(data.sr(12)),
            borderSide: BorderSide(color: AppColors.borderFor(context)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(data.sr(12)),
            borderSide: BorderSide(color: AppColors.borderFor(context)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(data.sr(12)),
            borderSide: BorderSide(color: AppColors.primaryGrEnd, width: 1.2),
          ),
        ),
      ),
    ],
  );
}
