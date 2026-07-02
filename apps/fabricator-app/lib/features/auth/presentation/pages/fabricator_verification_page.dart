import 'package:app/core/di/injector.dart';
import 'package:app/core/router/app_router.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/auth/domain/entities/fabricator_verification_submission.dart';
import 'package:app/features/auth/domain/usecases/load_auth_sign_up_draft_usecase.dart';
import 'package:app/features/auth/presentation/cubit/fabricator_verification_cubit.dart';
import 'package:app/shared/widgets/responsive_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:go_router/go_router.dart';

class FabricatorVerificationPage extends StatefulWidget {
  const FabricatorVerificationPage({super.key});

  @override
  State<FabricatorVerificationPage> createState() =>
      _FabricatorVerificationPageState();
}

class _FabricatorVerificationPageState
    extends State<FabricatorVerificationPage> {
  static const _designWidth = 375.0;
  static const _designHeight = 812.0;
  static const List<String> _workCategoryOptions = <String>[
    'FWC-1',
    'FWC-2',
    'FWC-3',
  ];

  final TextEditingController _companyNameController = TextEditingController();
  final TextEditingController _companyPersonController =
      TextEditingController();
  final TextEditingController _ntnController = TextEditingController();
  final TextEditingController _contactNameController = TextEditingController();
  final TextEditingController _contactMobileController =
      TextEditingController();
  final TextEditingController _businessLocationController =
      TextEditingController();
  String? _selectedWorkCategory;

  static const int _maxLicenseBytes = 5 * 1024 * 1024;
  late final LoadAuthSignUpDraftUseCase _loadDraft =
      getIt<LoadAuthSignUpDraftUseCase>();
  late final FabricatorVerificationCubit _verificationCubit =
      getIt<FabricatorVerificationCubit>();
  final ImagePicker _imagePicker = ImagePicker();
  String _companyLicenseLabel = 'JPG, PNG (Max 5MB)';
  bool _isPickingLicense = false;
  XFile? _selectedCompanyLicense;

  @override
  void initState() {
    super.initState();
    _contactMobileController.text = _loadDraft().phoneNumber;
  }

  @override
  void dispose() {
    _companyNameController.dispose();
    _companyPersonController.dispose();
    _ntnController.dispose();
    _contactNameController.dispose();
    _contactMobileController.dispose();
    _businessLocationController.dispose();
    _verificationCubit.close();
    super.dispose();
  }

  bool get _canSubmit =>
      !_isSubmitting &&
      _companyNameController.text.trim().isNotEmpty &&
      _companyPersonController.text.trim().isNotEmpty &&
      _ntnController.text.trim().isNotEmpty &&
      (_selectedWorkCategory?.trim().isNotEmpty ?? false) &&
      _contactNameController.text.trim().isNotEmpty &&
      _contactMobileController.text.trim().isNotEmpty &&
      _businessLocationController.text.trim().isNotEmpty &&
      _selectedCompanyLicense != null;

  Future<void> _pickCompanyLicense() async {
    if (_isPickingLicense) return;
    setState(() => _isPickingLicense = true);
    try {
      final picked = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 100,
      );
      if (!mounted || picked == null) return;
      final extension = picked.path.split('.').last.toLowerCase();
      final isAllowed =
          extension == 'jpg' || extension == 'jpeg' || extension == 'png';
      if (!isAllowed) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select a JPG or PNG image.')),
        );
        return;
      }
      final bytes = await picked.length();
      if (!mounted) return;
      if (bytes > _maxLicenseBytes) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Company license must be 5 MB or smaller.'),
          ),
        );
        return;
      }
      setState(() {
        _selectedCompanyLicense = picked;
        _companyLicenseLabel = picked.name;
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not pick company license. Please try again.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isPickingLicense = false);
      }
    }
  }

  bool get _isSubmitting =>
      _verificationCubit.state.status ==
      FabricatorVerificationStatus.submitting;

  Future<void> _submitVerification() async {
    final selectedLicense = _selectedCompanyLicense;
    if (!_canSubmit || selectedLicense == null) return;

    await _verificationCubit.submit(
      FabricatorVerificationSubmission(
        companyName: _companyNameController.text.trim(),
        companyPersonName: _companyPersonController.text.trim(),
        ntnNumber: _ntnController.text.trim(),
        fabricatedWorkCategoryCode: _selectedWorkCategory!.trim(),
        contactPersonName: _contactNameController.text.trim(),
        contactPersonMobileNumber: _contactMobileController.text.trim(),
        businessLocation: _businessLocationController.text.trim(),
        licenseFilePath: selectedLicense.path,
        licenseFileName: selectedLicense.name,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _verificationCubit,
      child: BlocConsumer<FabricatorVerificationCubit, FabricatorVerificationState>(
        listener: (context, state) async {
          if (state.status == FabricatorVerificationStatus.success) {
            await showDialog<void>(
              context: context,
              barrierDismissible: false,
              builder: (context) => const _AdminApprovalDialog(),
            );
            if (!context.mounted) return;
            context.goNamed(AppRouter.fabricatorApprovalPending);
            return;
          }
          final error = state.errorMessage;
          if (state.status == FabricatorVerificationStatus.failure &&
              error != null &&
              error.isNotEmpty) {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text(error)));
            context.read<FabricatorVerificationCubit>().clearError();
          }
        },
        builder: (context, state) {
          final isSubmitting =
              state.status == FabricatorVerificationStatus.submitting;
          return ResponsivePage(
            designWidth: _designWidth,
            designHeight: _designHeight,
            backgroundColor: const Color(0xFFF4F7F5),
            statusBarForegroundColor: Colors.black,
            builder: (context, data) {
              final isDark = AppColors.isDark(context);
              final cardColor = AppColors.surfaceFor(context);
              final borderColor = AppColors.borderFor(context);
              final titleColor = AppColors.textFor(context);
              final secondaryColor = AppColors.mutedFor(context);
              final fieldFill = isDark
                  ? AppColors.darkSurface.withValues(alpha: 0.92)
                  : Colors.white;

              return Column(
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
                            onTap: () {
                              if (Navigator.of(context).canPop()) {
                                Navigator.of(context).pop();
                              } else {
                                context.goNamed(AppRouter.loginSignupSixSignIn);
                              }
                            },
                            borderRadius: BorderRadius.circular(data.sr(18)),
                            child: Container(
                              width: data.sr(28),
                              height: data.sr(28),
                              decoration: BoxDecoration(
                                color: cardColor,
                                shape: BoxShape.circle,
                                border: Border.all(color: borderColor),
                              ),
                              child: const Icon(
                                Icons.arrow_back_rounded,
                                size: 16,
                                color: Color(0xFF394150),
                              ),
                            ),
                          ),
                          SizedBox(width: data.sx(12)),
                          Expanded(
                            child: Center(
                              child: Text(
                                'Fabricator Verification',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: titleColor,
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
                        data.sy(24),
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
                              color: cardColor,
                              borderRadius: BorderRadius.circular(data.sr(18)),
                              border: Border.all(color: borderColor),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Complete this form to get verified and apply for projects',
                                  style: TextStyle(
                                    color: secondaryColor,
                                    fontWeight: FontWeight.w400,
                                    fontSize: data.sp(12).clamp(11.0, 12.0),
                                    height: 1.4,
                                  ),
                                ),
                                SizedBox(height: data.sy(18)),
                                _VerificationField(
                                  data: data,
                                  label: 'Company Name *',
                                  hintText: 'Enter your company name',
                                  controller: _companyNameController,
                                  fillColor: fieldFill,
                                  borderColor: borderColor,
                                ),
                                SizedBox(height: data.sy(14)),
                                _VerificationField(
                                  data: data,
                                  label: 'Company Person Name *',
                                  hintText: 'Enter your company person name',
                                  controller: _companyPersonController,
                                  fillColor: fieldFill,
                                  borderColor: borderColor,
                                ),
                                SizedBox(height: data.sy(14)),
                                _VerificationField(
                                  data: data,
                                  label: 'NTN Number *',
                                  hintText: 'Enter your NTN number',
                                  controller: _ntnController,
                                  fillColor: fieldFill,
                                  borderColor: borderColor,
                                ),
                                SizedBox(height: data.sy(14)),
                                _VerificationDropdownField(
                                  data: data,
                                  label: 'Fabricated Work Category *',
                                  hintText: 'Select fabricated work category',
                                  value: _selectedWorkCategory,
                                  options: _workCategoryOptions,
                                  fillColor: fieldFill,
                                  borderColor: borderColor,
                                  onChanged: isSubmitting
                                      ? null
                                      : (value) {
                                          setState(() {
                                            _selectedWorkCategory = value;
                                          });
                                        },
                                ),
                                SizedBox(height: data.sy(14)),
                                _VerificationField(
                                  data: data,
                                  label: 'Contact Person Name *',
                                  hintText: 'Enter contact person name',
                                  controller: _contactNameController,
                                  fillColor: fieldFill,
                                  borderColor: borderColor,
                                ),
                                SizedBox(height: data.sy(14)),
                                _VerificationField(
                                  data: data,
                                  label: 'Contact Person Mobile Number *',
                                  hintText: '+92 300 1234567',
                                  controller: _contactMobileController,
                                  fillColor: fieldFill,
                                  borderColor: borderColor,
                                  keyboardType: TextInputType.phone,
                                ),
                                SizedBox(height: data.sy(14)),
                                _VerificationField(
                                  data: data,
                                  label: 'Business Location *',
                                  hintText: 'Enter your business location',
                                  controller: _businessLocationController,
                                  fillColor: fieldFill,
                                  borderColor: borderColor,
                                ),
                                SizedBox(height: data.sy(14)),
                                Text(
                                  'Upload Company License *',
                                  style: TextStyle(
                                    color: titleColor,
                                    fontWeight: FontWeight.w600,
                                    fontSize: data.sp(11).clamp(10.0, 11.5),
                                  ),
                                ),
                                SizedBox(height: data.sy(6)),
                                InkWell(
                                  onTap: isSubmitting
                                      ? null
                                      : _pickCompanyLicense,
                                  borderRadius: BorderRadius.circular(
                                    data.sr(14),
                                  ),
                                  child: Container(
                                    width: double.infinity,
                                    padding: EdgeInsets.symmetric(
                                      horizontal: data.sx(16),
                                      vertical: data.sy(22),
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF6FBF8),
                                      borderRadius: BorderRadius.circular(
                                        data.sr(14),
                                      ),
                                      border: Border.all(color: borderColor),
                                    ),
                                    child: Column(
                                      children: [
                                        _isPickingLicense
                                            ? SizedBox(
                                                width: data.sr(24),
                                                height: data.sr(24),
                                                child:
                                                    CircularProgressIndicator(
                                                      strokeWidth: 2.2,
                                                      color: AppColors
                                                          .primaryGrStart,
                                                    ),
                                              )
                                            : Icon(
                                                _selectedCompanyLicense == null
                                                    ? Icons.file_upload_outlined
                                                    : Icons.task_alt_rounded,
                                                color: AppColors.primaryGrStart,
                                                size: data.sr(28),
                                              ),
                                        SizedBox(height: data.sy(8)),
                                        Text(
                                          _selectedCompanyLicense == null
                                              ? 'Click to upload'
                                              : 'License selected',
                                          style: TextStyle(
                                            color: titleColor,
                                            fontWeight: FontWeight.w500,
                                            fontSize: data
                                                .sp(13)
                                                .clamp(12.0, 13.0),
                                          ),
                                        ),
                                        SizedBox(height: data.sy(4)),
                                        Text(
                                          _companyLicenseLabel,
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            color:
                                                _selectedCompanyLicense == null
                                                ? secondaryColor
                                                : AppColors.primaryGrStart,
                                            fontWeight: FontWeight.w400,
                                            fontSize: data
                                                .sp(11)
                                                .clamp(10.0, 11.0),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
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
                                gradient: LinearGradient(
                                  begin: Alignment.centerLeft,
                                  end: Alignment.centerRight,
                                  colors: _canSubmit
                                      ? const [
                                          Color(0xFF4C8F70),
                                          Color(0xFF3A7057),
                                        ]
                                      : const [
                                          Color(0xFFB6C2BD),
                                          Color(0xFFA9B7B1),
                                        ],
                                ),
                                borderRadius: BorderRadius.circular(
                                  data.sr(10),
                                ),
                              ),
                              child: Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(
                                    data.sr(10),
                                  ),
                                  onTap: _canSubmit
                                      ? _submitVerification
                                      : null,
                                  child: Center(
                                    child: isSubmitting
                                        ? const SizedBox(
                                            width: 22,
                                            height: 22,
                                            child: CircularProgressIndicator(
                                              color: Colors.white,
                                              strokeWidth: 2.5,
                                            ),
                                          )
                                        : Text(
                                            'Submit',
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
                            'Your verification request will be reviewed within 24-48 hours',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: secondaryColor,
                              fontWeight: FontWeight.w400,
                              fontSize: data.sp(11).clamp(10.0, 11.0),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class _VerificationDropdownField extends StatelessWidget {
  const _VerificationDropdownField({
    required this.data,
    required this.label,
    required this.hintText,
    required this.value,
    required this.options,
    required this.fillColor,
    required this.borderColor,
    required this.onChanged,
  });

  final ResponsivePageData data;
  final String label;
  final String hintText;
  final String? value;
  final List<String> options;
  final Color fillColor;
  final Color borderColor;
  final ValueChanged<String?>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: AppColors.textFor(context),
            fontWeight: FontWeight.w600,
            fontSize: data.sp(11).clamp(10.0, 11.5),
          ),
        ),
        SizedBox(height: data.sy(6)),
        DropdownButtonFormField<String>(
          initialValue: value,
          onChanged: onChanged,
          isExpanded: true,
          icon: const Icon(Icons.keyboard_arrow_down_rounded),
          dropdownColor: fillColor,
          decoration: InputDecoration(
            isDense: true,
            filled: true,
            fillColor: fillColor,
            hintText: hintText,
            hintStyle: TextStyle(
              color: AppColors.mutedFor(context),
              fontWeight: FontWeight.w400,
              fontSize: data.sp(12).clamp(11.0, 12.5),
            ),
            contentPadding: EdgeInsets.symmetric(
              horizontal: data.sx(14),
              vertical: data.sy(13),
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(data.sr(12)),
              borderSide: BorderSide(color: borderColor),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(data.sr(12)),
              borderSide: BorderSide(color: borderColor),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(data.sr(12)),
              borderSide: const BorderSide(
                color: Color(0xFF4C8F70),
                width: 1.2,
              ),
            ),
          ),
          items: options
              .map(
                (option) => DropdownMenuItem<String>(
                  value: option,
                  child: Text(
                    option,
                    style: TextStyle(
                      color: AppColors.textFor(context),
                      fontWeight: FontWeight.w500,
                      fontSize: data.sp(12).clamp(11.0, 12.5),
                    ),
                  ),
                ),
              )
              .toList(growable: false),
        ),
      ],
    );
  }
}

class _VerificationField extends StatelessWidget {
  const _VerificationField({
    required this.data,
    required this.label,
    required this.hintText,
    required this.controller,
    required this.fillColor,
    required this.borderColor,
    this.keyboardType,
  });

  final ResponsivePageData data;
  final String label;
  final String hintText;
  final TextEditingController controller;
  final Color fillColor;
  final Color borderColor;
  final TextInputType? keyboardType;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: AppColors.textFor(context),
            fontWeight: FontWeight.w600,
            fontSize: data.sp(11).clamp(10.0, 11.5),
          ),
        ),
        SizedBox(height: data.sy(6)),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          cursorColor: AppColors.primaryGrStart,
          decoration: InputDecoration(
            isDense: true,
            filled: true,
            fillColor: fillColor,
            hintText: hintText,
            hintStyle: TextStyle(
              color: AppColors.mutedFor(context),
              fontWeight: FontWeight.w400,
              fontSize: data.sp(12).clamp(11.0, 12.5),
            ),
            contentPadding: EdgeInsets.symmetric(
              horizontal: data.sx(14),
              vertical: data.sy(13),
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(data.sr(12)),
              borderSide: BorderSide(color: borderColor),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(data.sr(12)),
              borderSide: BorderSide(color: borderColor),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(data.sr(12)),
              borderSide: const BorderSide(
                color: Color(0xFF4C8F70),
                width: 1.2,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _AdminApprovalDialog extends StatelessWidget {
  const _AdminApprovalDialog();

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 42),
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFD6DADF), width: 2),
              ),
              child: const Icon(
                Icons.schedule_rounded,
                size: 30,
                color: Color(0xFF9AA1AA),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Waiting For Admin Confirmation',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Color(0xFF4A5565),
                fontSize: 20,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Your request has been submitted successfully and is now waiting for admin approval.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Color(0xFF6A7282),
                fontSize: 12,
                fontWeight: FontWeight.w400,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: TextButton(
                onPressed: () => Navigator.of(context).pop(),
                style: TextButton.styleFrom(
                  backgroundColor: const Color(0xFFF1F5F3),
                  foregroundColor: const Color(0xFF3A7057),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text('OK'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
