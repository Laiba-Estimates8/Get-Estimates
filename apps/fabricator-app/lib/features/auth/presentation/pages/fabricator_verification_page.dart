import 'dart:async';
import 'dart:io';

import 'package:app/core/di/injector.dart';
import 'package:app/core/navigation/route_args.dart';
import 'package:app/core/router/app_router.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/auth/application/models/selected_verification_license.dart';
import 'package:app/features/auth/domain/entities/fabricator_verification_draft.dart';
import 'package:app/features/auth/domain/entities/fabricator_verification_submission.dart';
import 'package:app/features/auth/domain/usecases/load_auth_sign_up_draft_usecase.dart';
import 'package:app/features/auth/domain/usecases/clear_fabricator_verification_draft_usecase.dart';
import 'package:app/features/auth/domain/usecases/load_fabricator_verification_draft_usecase.dart';
import 'package:app/features/auth/domain/usecases/save_fabricator_verification_draft_usecase.dart';
import 'package:app/features/auth/presentation/cubit/fabricator_verification_cubit.dart';
import 'package:app/features/auth/presentation/widgets/fabricator_approval_pending_sheet.dart';
import 'package:app/shared/config/fabricator_category_map.dart';
import 'package:app/shared/widgets/responsive_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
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
  Timer? _draftSaveDebounce;
  String _lastPersistedDocumentsSignature = '';
  bool _draftRestoreStarted = false;

  late final LoadAuthSignUpDraftUseCase _loadDraft =
      getIt<LoadAuthSignUpDraftUseCase>();
  late final LoadFabricatorVerificationDraftUseCase _loadVerificationDraft =
      getIt<LoadFabricatorVerificationDraftUseCase>();
  late final ClearFabricatorVerificationDraftUseCase _clearVerificationDraft =
      getIt<ClearFabricatorVerificationDraftUseCase>();
  late final SaveFabricatorVerificationDraftUseCase _saveVerificationDraft =
      getIt<SaveFabricatorVerificationDraftUseCase>();
  late final FabricatorVerificationCubit _verificationCubit =
      getIt<FabricatorVerificationCubit>();

  @override
  void initState() {
    super.initState();
    _attachDraftListeners();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_draftRestoreStarted) return;
    _draftRestoreStarted = true;
    unawaited(_restoreDraft());
  }

  @override
  void dispose() {
    _draftSaveDebounce?.cancel();
    _companyNameController.dispose();
    _companyPersonController.dispose();
    _ntnController.dispose();
    _contactNameController.dispose();
    _contactMobileController.dispose();
    _businessLocationController.dispose();
    _verificationCubit.close();
    super.dispose();
  }

  void _attachDraftListeners() {
    final controllers = <TextEditingController>[
      _companyNameController,
      _companyPersonController,
      _ntnController,
      _contactNameController,
      _contactMobileController,
      _businessLocationController,
    ];
    for (final controller in controllers) {
      controller.addListener(_scheduleDraftSave);
    }
  }

  Future<void> _restoreDraft() async {
    final routeArgs = RouteArgs.fromContext(context);
    final routePhoneNumber = RouteArgs.string(routeArgs, 'phoneNumber') ?? '';
    final routeFullName = RouteArgs.string(routeArgs, 'fullName') ?? '';
    final routeCity = RouteArgs.string(routeArgs, 'city') ?? '';
    final savedDraft = await _loadVerificationDraft();
    final signUpDraft = _loadDraft();
    final draft =
        savedDraft ??
        FabricatorVerificationDraft(
          contactPersonName: routeFullName.trim(),
          contactPersonMobileNumber: routePhoneNumber.trim().isNotEmpty
              ? routePhoneNumber.trim()
              : signUpDraft.phoneNumber,
          businessLocation: routeCity.trim(),
        );
    if (!mounted) return;
    _companyNameController.text = draft.companyName;
    _companyPersonController.text = draft.companyPersonName;
    _ntnController.text = draft.ntnNumber;
    _selectedWorkCategory = draft.workCategoryCode.trim().isEmpty
        ? null
        : draft.workCategoryCode.trim();
    _contactNameController.text = draft.contactPersonName.trim().isNotEmpty
        ? draft.contactPersonName
        : routeFullName.trim();
    _contactMobileController.text = routePhoneNumber.trim().isNotEmpty
        ? routePhoneNumber.trim()
        : draft.contactPersonMobileNumber;
    _businessLocationController.text = draft.businessLocation.trim().isNotEmpty
        ? draft.businessLocation
        : routeCity.trim();
    final restoredDocuments = draft.registrationDocuments
        .where((document) => File(document.filePath).existsSync())
        .map(
          (document) => SelectedVerificationLicense(
            filePath: document.filePath,
            fileName: document.fileName,
            byteLength: document.byteLength,
          ),
        )
        .toList(growable: false);
    _verificationCubit.restoreSelectedLicenses(restoredDocuments);
    _lastPersistedDocumentsSignature = _documentsSignature(restoredDocuments);
    setState(() {});
  }

  void _scheduleDraftSave() {
    _draftSaveDebounce?.cancel();
    _draftSaveDebounce = Timer(
      const Duration(milliseconds: 250),
      () => unawaited(_persistDraft()),
    );
  }

  Future<void> _persistDraft() async {
    final selectedLicenses = _verificationCubit.state.selectedLicenses;
    final firstLicense = selectedLicenses.isEmpty
        ? null
        : selectedLicenses.first;
    final draft = FabricatorVerificationDraft(
      companyName: _companyNameController.text.trim(),
      companyPersonName: _companyPersonController.text.trim(),
      ntnNumber: _ntnController.text.trim(),
      workCategoryCode: (_selectedWorkCategory ?? '').trim(),
      contactPersonName: _contactNameController.text.trim(),
      contactPersonMobileNumber: _contactMobileController.text.trim(),
      businessLocation: _businessLocationController.text.trim(),
      licenseFilePath: firstLicense?.filePath ?? '',
      licenseFileName: firstLicense?.fileName ?? '',
      registrationDocuments: selectedLicenses
          .map(
            (license) => FabricatorVerificationDraftDocument(
              filePath: license.filePath,
              fileName: license.fileName,
              byteLength: license.byteLength,
            ),
          )
          .toList(growable: false),
    );
    if (draft.isEmpty) {
      await _clearVerificationDraft();
      return;
    }
    await _saveVerificationDraft(draft);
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
      _verificationCubit.state.hasSelectedLicense;

  bool get _isSubmitting =>
      _verificationCubit.state.status ==
      FabricatorVerificationStatus.submitting;

  Future<void> _submitVerification() async {
    final selectedLicenses = _verificationCubit.state.selectedLicenses;
    if (!_canSubmit || selectedLicenses.isEmpty) return;
    final firstLicense = selectedLicenses.first;

    await _verificationCubit.submit(
      FabricatorVerificationSubmission(
        companyName: _companyNameController.text.trim(),
        companyPersonName: _companyPersonController.text.trim(),
        ntnNumber: _ntnController.text.trim(),
        workCategoryCode: _selectedWorkCategory!.trim(),
        contactPersonName: _contactNameController.text.trim(),
        contactPersonMobileNumber: _contactMobileController.text.trim(),
        businessLocation: _businessLocationController.text.trim(),
        licenseFilePath: firstLicense.filePath,
        licenseFileName: firstLicense.fileName,
        registrationDocuments: selectedLicenses
            .map(
              (license) => SelectedRegistrationDocument(
                filePath: license.filePath,
                fileName: license.fileName,
                byteLength: license.byteLength,
                contentType: license.contentType,
              ),
            )
            .toList(growable: false),
      ),
    );
  }

  String _documentsSignature(List<SelectedVerificationLicense> documents) {
    return documents
        .map((document) => '${document.filePath}:${document.byteLength}')
        .join('|');
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _verificationCubit,
      child: BlocConsumer<FabricatorVerificationCubit, FabricatorVerificationState>(
        listener: (context, state) async {
          final nextDocumentsSignature = _documentsSignature(
            state.selectedLicenses,
          );
          if (_lastPersistedDocumentsSignature != nextDocumentsSignature) {
            _lastPersistedDocumentsSignature = nextDocumentsSignature;
            unawaited(_persistDraft());
          }
          if (state.status == FabricatorVerificationStatus.success) {
            if (!context.mounted) return;
            await FabricatorApprovalPendingSheet.show(context);
            if (!context.mounted) return;
            context.goNamed(AppRouter.fabricatorInterface);
            return;
          }
          final error = state.errorMessage;
          if (error != null && error.isNotEmpty) {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text(error)));
            context.read<FabricatorVerificationCubit>().clearError();
          }
        },
        builder: (context, state) {
          final isSubmitting =
              state.status == FabricatorVerificationStatus.submitting;
          final isPickingLicense = state.isPickingLicense;
          return ResponsivePage(
            designWidth: _designWidth,
            designHeight: _designHeight,
            backgroundColor: AppColors.isDark(context)
                ? AppColors.darkBackground
                : const Color(0xFFF4F7F5),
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
                              context.goNamed(AppRouter.fabricatorInterface);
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
                                  options: FabricatorCategoryMap.workCategories
                                      .map(
                                        (category) => _DropdownOption(
                                          value: category.code,
                                          label: category.label,
                                        ),
                                      )
                                      .toList(growable: false),
                                  fillColor: fieldFill,
                                  borderColor: borderColor,
                                  onChanged: isSubmitting
                                      ? null
                                      : (value) {
                                          setState(() {
                                            _selectedWorkCategory = value;
                                          });
                                          _scheduleDraftSave();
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
                                  'Upload Company Registration documents *',
                                  style: TextStyle(
                                    color: titleColor,
                                    fontWeight: FontWeight.w600,
                                    fontSize: data.sp(11).clamp(10.0, 11.5),
                                  ),
                                ),
                                SizedBox(height: data.sy(6)),
                                InkWell(
                                  onTap: isSubmitting || isPickingLicense
                                      ? null
                                      : _verificationCubit.pickCompanyLicense,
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
                                        isPickingLicense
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
                                                state.selectedLicenses.isEmpty
                                                    ? Icons.file_upload_outlined
                                                    : Icons.task_alt_rounded,
                                                color: AppColors.primaryGrStart,
                                                size: data.sr(28),
                                              ),
                                        SizedBox(height: data.sy(8)),
                                        Text(
                                          state.selectedLicenses.isEmpty
                                              ? 'Click to upload'
                                              : 'Add more files',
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
                                          state.licenseLabel,
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            color:
                                                state.selectedLicenses.isEmpty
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
                                if (state.selectedLicenses.isNotEmpty) ...[
                                  SizedBox(height: data.sy(10)),
                                  ...state.selectedLicenses.map(
                                    (document) => Padding(
                                      padding: EdgeInsets.only(
                                        bottom: data.sy(8).clamp(6.0, 10.0),
                                      ),
                                      child: Container(
                                        padding: EdgeInsets.symmetric(
                                          horizontal: data.sx(12),
                                          vertical: data.sy(10),
                                        ),
                                        decoration: BoxDecoration(
                                          color: fieldFill,
                                          borderRadius: BorderRadius.circular(
                                            data.sr(12),
                                          ),
                                          border: Border.all(
                                            color: borderColor,
                                          ),
                                        ),
                                        child: Row(
                                          children: [
                                            Icon(
                                              document.extension == 'pdf'
                                                  ? Icons.picture_as_pdf_rounded
                                                  : Icons.image_rounded,
                                              color: AppColors.primaryGrStart,
                                              size: data.sr(20),
                                            ),
                                            SizedBox(width: data.sx(8)),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    document.fileName,
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: TextStyle(
                                                      color: titleColor,
                                                      fontWeight:
                                                          FontWeight.w500,
                                                      fontSize: data
                                                          .sp(12)
                                                          .clamp(11.0, 12.0),
                                                    ),
                                                  ),
                                                  SizedBox(height: data.sy(2)),
                                                  Text(
                                                    document.sizeLabel,
                                                    style: TextStyle(
                                                      color: secondaryColor,
                                                      fontWeight:
                                                          FontWeight.w400,
                                                      fontSize: data
                                                          .sp(10)
                                                          .clamp(9.0, 10.0),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            TextButton(
                                              onPressed:
                                                  isSubmitting ||
                                                      isPickingLicense
                                                  ? null
                                                  : () {
                                                      _verificationCubit
                                                          .removeSelectedLicense(
                                                            document.filePath,
                                                          );
                                                    },
                                              child: const Text('Remove'),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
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

class _DropdownOption {
  const _DropdownOption({required this.value, required this.label});

  final String value;
  final String label;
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
  final List<_DropdownOption> options;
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
                  value: option.value,
                  child: Text(
                    option.label,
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
