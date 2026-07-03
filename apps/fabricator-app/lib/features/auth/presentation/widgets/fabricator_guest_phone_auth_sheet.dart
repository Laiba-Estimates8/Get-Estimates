import 'package:app/core/di/injector.dart';
import 'package:app/core/router/app_router.dart';
import 'package:app/core/storage/local_storage_service.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/auth/application/usecases/complete_guest_fabricator_profile_usecase.dart';
import 'package:app/features/auth/domain/entities/fabricator_auth_access_state.dart';
import 'package:app/features/auth/domain/entities/fabricator_guest_profile_input.dart';
import 'package:app/features/auth/domain/usecases/load_auth_sign_up_draft_usecase.dart';
import 'package:app/features/auth/domain/usecases/load_pending_phone_verification_usecase.dart';
import 'package:app/features/auth/domain/usecases/save_auth_sign_up_draft_usecase.dart';
import 'package:app/features/auth/presentation/cubit/otp_verification_cubit.dart';
import 'package:app/features/auth/presentation/cubit/phone_entry_cubit.dart';
import 'package:app/features/auth/presentation/widgets/fabricator_auth_gate.dart';
import 'package:app/shared/widgets/app_message_popup.dart';
import 'package:app/shared/widgets/phone_verification_status_dialog.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

enum FabricatorGuestAuthSheetStep { phone, otp, profile }

class FabricatorGuestPhoneAuthSheet extends StatefulWidget {
  const FabricatorGuestPhoneAuthSheet({
    super.key,
    required this.hostContext,
    required this.title,
    required this.message,
    this.resumeInline = false,
  });

  final BuildContext hostContext;
  final String title;
  final String message;
  final bool resumeInline;

  static Future<bool?> show(
    BuildContext context, {
    required BuildContext hostContext,
    required String title,
    required String message,
    bool resumeInline = false,
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => FabricatorGuestPhoneAuthSheet(
        hostContext: hostContext,
        title: title,
        message: message,
        resumeInline: resumeInline,
      ),
    );
  }

  @override
  State<FabricatorGuestPhoneAuthSheet> createState() =>
      _FabricatorGuestPhoneAuthSheetState();
}

class _FabricatorGuestPhoneAuthSheetState
    extends State<FabricatorGuestPhoneAuthSheet>
    with WidgetsBindingObserver {
  static const String _kInitialVerificationMessage =
      'Please wait while we confirm this app installation. A secure verification window may open if Google needs an extra check.';
  static const Duration _kSuccessDelay = Duration(milliseconds: 900);

  late final PhoneEntryCubit _phoneCubit = getIt<PhoneEntryCubit>();
  late final OtpVerificationCubit _otpCubit = getIt<OtpVerificationCubit>();
  late final LoadAuthSignUpDraftUseCase _loadDraft =
      getIt<LoadAuthSignUpDraftUseCase>();
  late final SaveAuthSignUpDraftUseCase _saveDraft =
      getIt<SaveAuthSignUpDraftUseCase>();
  late final LoadPendingPhoneVerificationUseCase _loadPendingPhoneVerification =
      getIt<LoadPendingPhoneVerificationUseCase>();
  late final CompleteGuestFabricatorProfileUseCase _completeGuestProfile =
      getIt<CompleteGuestFabricatorProfileUseCase>();

  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _otpController = TextEditingController();
  final TextEditingController _fullNameController = TextEditingController();
  final FocusNode _otpFocusNode = FocusNode();
  final PhoneVerificationDialogController _verificationDialog =
      PhoneVerificationDialogController();

  FabricatorGuestAuthSheetStep _step = FabricatorGuestAuthSheetStep.phone;
  bool _hasAcceptedTerms = true;
  bool _attemptedProfileSubmit = false;
  bool _submittingProfile = false;
  String? _selectedCity;
  String? _verificationId;
  String _phoneNumber = '';
  String _profileError = '';

  static const List<String> _pakistanCities = [
    'Abbottabad',
    'Bahawalpur',
    'Chiniot',
    'Dera Ghazi Khan',
    'Faisalabad',
    'Gujranwala',
    'Gujrat',
    'Hyderabad',
    'Islamabad',
    'Jhelum',
    'Karachi',
    'Kasur',
    'Khuzdar',
    'Lahore',
    'Larkana',
    'Mardan',
    'Mingora',
    'Mirpur Khas',
    'Multan',
    'Nawabshah',
    'Okara',
    'Peshawar',
    'Quetta',
    'Rahim Yar Khan',
    'Rawalpindi',
    'Sahiwal',
    'Sargodha',
    'Sialkot',
    'Sukkur',
    'Swat',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final pending = _loadPendingPhoneVerification();
    final draft = _loadDraft();
    _fullNameController.text = draft.fullName;
    _selectedCity = draft.city.trim().isEmpty ? null : draft.city.trim();
    _phoneNumber = pending?.phoneNumber ?? draft.phoneNumber.trim();
    if (_phoneNumber.isNotEmpty) {
      _phoneController.text = _phoneNumber
          .replaceAll(RegExp(r'[^0-9]'), '')
          .replaceFirst(RegExp(r'^92'), '');
      if (_phoneController.text.length > 10) {
        _phoneController.text = _phoneController.text.substring(
          _phoneController.text.length - 10,
        );
      }
    }
    _verificationId = pending?.verificationId;
    _step = _verificationId != null && _verificationId!.isNotEmpty
        ? FabricatorGuestAuthSheetStep.otp
        : FabricatorGuestAuthSheetStep.phone;
    _phoneCubit.initialize(
      restoredPendingPhoneAuth: false,
      initialPhoneNumber: _phoneController.text,
      allowGuestProfileCompletion: true,
    );
    _otpCubit.initialize(
      verificationId: _verificationId,
      phoneNumber: _phoneNumber,
      fullNameOverride: draft.fullName,
      allowGuestProfileCompletion: true,
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _phoneController.dispose();
    _otpController.dispose();
    _fullNameController.dispose();
    _otpFocusNode.dispose();
    _verificationDialog.disposeController();
    _phoneCubit.close();
    _otpCubit.close();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        mounted &&
        _verificationDialog.needsRestore) {
      _verificationDialog.ensureVisible(context);
    }
  }

  Future<void> _handlePhoneState(BuildContext context, PhoneEntryState state) async {
    switch (state.status) {
      case PhoneEntryStatus.sendingOtp:
      case PhoneEntryStatus.restoringPending:
        await _verificationDialog.showVerifying(
          context,
          message: _kInitialVerificationMessage,
        );
        break;
      case PhoneEntryStatus.codeSent:
      case PhoneEntryStatus.restoredPending:
        final args = state.navigation?.arguments ?? const <String, dynamic>{};
        _verificationId = args['verificationId'] as String?;
        _phoneNumber = (args['phoneNumber'] as String?) ?? _phoneNumber;
        _otpCubit.initialize(
          verificationId: _verificationId,
          phoneNumber: _phoneNumber,
          fullNameOverride: _fullNameController.text.trim(),
          allowGuestProfileCompletion: true,
        );
        if (!mounted) return;
        setState(() {
          _step = FabricatorGuestAuthSheetStep.otp;
        });
        await _verificationDialog.showSuccess(
          context,
          message: state.message ?? 'We sent an OTP to your phone number.',
        );
        return;
      case PhoneEntryStatus.verified:
        await _handleVerifiedNavigation(
          state.navigation,
          state.message ?? 'Your phone was verified successfully.',
        );
        return;
      case PhoneEntryStatus.failure:
        await _verificationDialog.showFailure(
          context,
          title: 'Verification failed',
          message: state.message ?? 'We could not verify this phone number.',
        );
        _phoneCubit.clearTransientState();
        return;
      case PhoneEntryStatus.idle:
        return;
    }
  }

  Future<void> _handleOtpState(BuildContext context, OtpVerificationState state) async {
    switch (state.status) {
      case OtpVerificationStatus.resendInProgress:
        await _verificationDialog.showVerifying(
          context,
          message: _kInitialVerificationMessage,
        );
        return;
      case OtpVerificationStatus.resendSuccess:
        if (state.verificationId != null && state.verificationId!.isNotEmpty) {
          _verificationId = state.verificationId;
        }
        await _verificationDialog.showSuccess(
          context,
          message: state.infoMessage ?? 'A new OTP has been sent to your phone.',
        );
        _otpCubit.clearTransientState();
        return;
      case OtpVerificationStatus.success:
        await _handleVerifiedNavigation(
          state.navigation,
          'Your phone was verified successfully.',
        );
        return;
      case OtpVerificationStatus.failure:
      case OtpVerificationStatus.resendFailure:
        await _verificationDialog.showFailure(
          context,
          title: 'Verification failed',
          message: state.errorMessage ?? 'Verification failed. Please try again.',
        );
        _otpCubit.clearTransientState();
        return;
      case OtpVerificationStatus.idle:
      case OtpVerificationStatus.submitting:
        return;
    }
  }

  Future<void> _handleVerifiedNavigation(
    dynamic navigation,
    String successMessage,
  ) async {
    if (navigation == null) {
      return;
    }
    if (navigation.requiresGuestProfileCompletion == true) {
      if (!mounted) return;
      setState(() {
        _step = FabricatorGuestAuthSheetStep.profile;
        _profileError = '';
        _attemptedProfileSubmit = false;
      });
      return;
    }

    final accessState = await FabricatorAuthGate.currentAccessState();
    if (!mounted) return;
    await _verificationDialog.showSuccess(context, message: successMessage);
    await Future<void>.delayed(_kSuccessDelay);
    if (!mounted) return;
    Navigator.of(context).pop(true);
    if (!widget.hostContext.mounted) return;

    if (widget.resumeInline) {
      return;
    }

    if (accessState == FabricatorAuthAccessState.verificationRequired) {
      if (!widget.hostContext.mounted) return;
      widget.hostContext.goNamed(
        AppRouter.fabricatorInterface,
        extra: const <String, dynamic>{'showVerificationRequiredSheet': true},
      );
      return;
    }

    if (accessState == FabricatorAuthAccessState.approvalPending) {
      if (!widget.hostContext.mounted) return;
      widget.hostContext.goNamed(
        AppRouter.fabricatorInterface,
        extra: const <String, dynamic>{'showApprovalPendingSheet': true},
      );
      return;
    }
    if (accessState == FabricatorAuthAccessState.approvalRejected) {
      if (!widget.hostContext.mounted) return;
      widget.hostContext.goNamed(
        AppRouter.fabricatorInterface,
        extra: const <String, dynamic>{'showApprovalRejectedSheet': true},
      );
      return;
    }

    await FabricatorAuthGate.completeAuthAndResume(widget.hostContext);
  }

  Future<void> _submitProfile() async {
    setState(() {
      _attemptedProfileSubmit = true;
      _profileError = '';
    });
    if (_fullNameController.text.trim().isEmpty ||
        (_selectedCity?.trim().isEmpty ?? true) ||
        !_hasAcceptedTerms ||
        _submittingProfile) {
      return;
    }

    final phoneNumber = _phoneNumber.isEmpty
        ? '+92${_phoneController.text.replaceAll(RegExp(r'\D'), '')}'
        : _phoneNumber;

    setState(() => _submittingProfile = true);
    await _saveDraft(
      _loadDraft().copyWith(
        fullName: _fullNameController.text.trim(),
        city: _selectedCity!.trim(),
        phoneNumber: phoneNumber,
      ),
    );
    try {
      await _completeGuestProfile(
        FabricatorGuestProfileInput(
          phoneNumber: phoneNumber,
          fullName: _fullNameController.text.trim(),
          city: _selectedCity!.trim(),
        ),
      );
      if (!mounted) return;
      setState(() => _submittingProfile = false);
      await LocalStorageService.instance.clearPendingFabricatorAuthIntent();
      if (!mounted) return;
      await _verificationDialog.showSuccess(
        context,
        message: 'Your fabricator account is ready. Complete verification to unlock protected actions.',
      );
      await Future<void>.delayed(_kSuccessDelay);
      if (!mounted) return;
      Navigator.of(context).pop(true);
      if (!widget.hostContext.mounted) return;
      widget.hostContext.goNamed(
        AppRouter.fabricatorInterface,
        extra: const <String, dynamic>{'showVerificationRequiredSheet': true},
      );
      return;
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _submittingProfile = false;
        _profileError = error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _handleBack() async {
    if (_submittingProfile) return;
    if (_step == FabricatorGuestAuthSheetStep.phone) {
      Navigator.of(context).pop(false);
      return;
    }
    if (_step == FabricatorGuestAuthSheetStep.profile) {
      return;
    }
    setState(() {
      _step = FabricatorGuestAuthSheetStep.phone;
    });
  }

  InputDecoration _inputDecoration({
    required BuildContext context,
    required String label,
    String? errorText,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InputDecoration(
      labelText: label,
      errorText: errorText,
      filled: true,
      fillColor: isDark ? AppColors.darkSurface : const Color(0xFFF8FBF9),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(
          color: isDark ? AppColors.darkBorder : const Color(0xFFD7D7D7),
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(
          color: isDark ? AppColors.darkBorder : const Color(0xFFD7D7D7),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Color(0xFF4C8F70), width: 1.3),
      ),
    );
  }

  Widget _buildTermsRow() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Checkbox(
          value: _hasAcceptedTerms,
          activeColor: const Color(0xFF4C8F70),
          visualDensity: VisualDensity.compact,
          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          onChanged: (value) {
            setState(() => _hasAcceptedTerms = value ?? false);
          },
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text.rich(
              TextSpan(
                style: TextStyle(
                  color: isDark
                      ? AppColors.darkMutedText
                      : const Color(0xFF5B6472),
                  height: 1.25,
                  fontSize: 12.5,
                ),
                children: [
                  const TextSpan(text: 'By continuing, you agree to our '),
                  TextSpan(
                    text: 'Terms Conditions',
                    style: const TextStyle(color: Color(0xFF2F7C5C)),
                    recognizer: TapGestureRecognizer()
                      ..onTap = () {
                        AppMessagePopup.show(
                          context,
                          message: 'Terms and Privacy screens will be linked here.',
                        );
                      },
                  ),
                  const TextSpan(text: ' and '),
                  TextSpan(
                    text: 'Privacy Policy.',
                    style: const TextStyle(color: Color(0xFF2F7C5C)),
                    recognizer: TapGestureRecognizer()
                      ..onTap = () {
                        AppMessagePopup.show(
                          context,
                          message: 'Terms and Privacy screens will be linked here.',
                        );
                      },
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPrimaryButton({
    required String label,
    required bool enabled,
    required VoidCallback onTap,
    bool loading = false,
  }) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: enabled
              ? const [Color(0xFF4C8F70), Color(0xFF3A7057)]
              : const [Color(0xFFB6C2BD), Color(0xFFA9B7B1)],
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: enabled ? onTap : null,
          child: SizedBox(
            height: 52,
            child: Center(
              child: loading
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2.5,
                      ),
                    )
                  : Text(
                      label,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return MultiBlocProvider(
      providers: [
        BlocProvider<PhoneEntryCubit>.value(value: _phoneCubit),
        BlocProvider<OtpVerificationCubit>.value(value: _otpCubit),
      ],
      child: MultiBlocListener(
        listeners: [
          BlocListener<PhoneEntryCubit, PhoneEntryState>(
            listener: _handlePhoneState,
          ),
          BlocListener<OtpVerificationCubit, OtpVerificationState>(
            listener: _handleOtpState,
          ),
        ],
        child: Padding(
          padding: EdgeInsets.only(bottom: bottomInset),
          child: PopScope(
            canPop: false,
            onPopInvokedWithResult: (didPop, _) async {
              if (didPop) return;
              await _handleBack();
            },
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: isDark
                    ? AppColors.darkBackground
                    : const Color(0xFFF0F5F3),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(30),
                ),
              ),
              child: SafeArea(
                top: false,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          InkWell(
                            borderRadius: BorderRadius.circular(20),
                            onTap: _handleBack,
                            child: Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: isDark
                                    ? Colors.white.withValues(alpha: 0.08)
                                    : Colors.white.withValues(alpha: 0.65),
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: Icon(
                                _step == FabricatorGuestAuthSheetStep.phone
                                    ? Icons.close_rounded
                                    : Icons.arrow_back_ios_new_rounded,
                                size: 18,
                                color: isDark
                                    ? Colors.white
                                    : const Color(0xFF1F2937),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                begin: Alignment.centerLeft,
                                end: Alignment.centerRight,
                                colors: [Color(0xFF4C8F70), Color(0xFF3A7057)],
                              ),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: const Icon(
                              Icons.verified_user_rounded,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              switch (_step) {
                                FabricatorGuestAuthSheetStep.phone =>
                                  widget.title,
                                FabricatorGuestAuthSheetStep.otp =>
                                  'Verify your OTP',
                                FabricatorGuestAuthSheetStep.profile =>
                                  'Complete Profile',
                              },
                              style: Theme.of(context).textTheme.headlineSmall
                                  ?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: isDark
                                        ? AppColors.darkText
                                        : const Color(0xFF252233),
                                  ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        switch (_step) {
                          FabricatorGuestAuthSheetStep.phone => widget.message,
                          FabricatorGuestAuthSheetStep.otp =>
                            'Enter the 6-digit code sent to $_phoneNumber.',
                          FabricatorGuestAuthSheetStep.profile =>
                            'We verified $_phoneNumber. Add your name and city to create your fabricator account.',
                        },
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: isDark
                              ? AppColors.darkMutedText
                              : const Color(0xFF5B6472),
                          height: 1.3,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                        decoration: BoxDecoration(
                          color: isDark ? AppColors.darkSurface : Colors.white,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: isDark
                                ? AppColors.darkBorder
                                : const Color(0xFFD7D7D7),
                          ),
                        ),
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 180),
                          child: switch (_step) {
                            FabricatorGuestAuthSheetStep.phone => BlocBuilder<
                                PhoneEntryCubit,
                                PhoneEntryState
                              >(
                                builder: (context, state) {
                                  final canSend =
                                      state.phoneDigits.length == 10 &&
                                      _hasAcceptedTerms &&
                                      !state.isBusy;
                                  if (_phoneController.text != state.phoneDigits) {
                                    _phoneController.value = TextEditingValue(
                                      text: state.phoneDigits,
                                      selection: TextSelection.collapsed(
                                        offset: state.phoneDigits.length,
                                      ),
                                    );
                                  }
                                  return Column(
                                    key: const ValueKey('phone-step'),
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      TextField(
                                        controller: _phoneController,
                                        keyboardType: TextInputType.phone,
                                        inputFormatters: <
                                          TextInputFormatter
                                        >[
                                          FilteringTextInputFormatter.digitsOnly,
                                          LengthLimitingTextInputFormatter(10),
                                        ],
                                        onChanged: _phoneCubit.updatePhoneInput,
                                        decoration: _inputDecoration(
                                          context: context,
                                          label: 'Phone number',
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        'Pakistan mobile number only. Example: 3001234567',
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall
                                            ?.copyWith(
                                              color: isDark
                                                  ? AppColors.darkMutedText
                                                  : const Color(0xFF6B7280),
                                            ),
                                      ),
                                      const SizedBox(height: 12),
                                      _buildTermsRow(),
                                      const SizedBox(height: 14),
                                      _buildPrimaryButton(
                                        label: 'Send OTP',
                                        enabled: canSend,
                                        loading: state.isBusy,
                                        onTap: () {
                                          _phoneCubit.setAgreed(_hasAcceptedTerms);
                                          _phoneCubit.sendOtp();
                                        },
                                      ),
                                    ],
                                  );
                                },
                              ),
                            FabricatorGuestAuthSheetStep.otp => BlocBuilder<
                                OtpVerificationCubit,
                                OtpVerificationState
                              >(
                                builder: (context, state) {
                                  if (_otpController.text != state.otpCode) {
                                    _otpController.value = TextEditingValue(
                                      text: state.otpCode,
                                      selection: TextSelection.collapsed(
                                        offset: state.otpCode.length,
                                      ),
                                    );
                                  }
                                  return Column(
                                    key: const ValueKey('otp-step'),
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      TextField(
                                        controller: _otpController,
                                        focusNode: _otpFocusNode,
                                        keyboardType: TextInputType.number,
                                        autofillHints: const [
                                          AutofillHints.oneTimeCode,
                                        ],
                                        inputFormatters: [
                                          FilteringTextInputFormatter.digitsOnly,
                                          LengthLimitingTextInputFormatter(6),
                                        ],
                                        onChanged: _otpCubit.updateOtpCode,
                                        decoration: _inputDecoration(
                                          context: context,
                                          label: 'Enter OTP',
                                          errorText: state.errorMessage,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        'If Google opens a secure verification window during resend, complete it and come back here. We will keep your place.',
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall
                                            ?.copyWith(
                                              color: isDark
                                                  ? AppColors.darkMutedText
                                                  : const Color(0xFF6B7280),
                                              height: 1.35,
                                            ),
                                      ),
                                      const SizedBox(height: 12),
                                      _buildPrimaryButton(
                                        label: 'Verify OTP',
                                        enabled: state.canConfirm,
                                        loading: state.isLoading,
                                        onTap: _otpCubit.verifyOtp,
                                      ),
                                      const SizedBox(height: 8),
                                      TextButton(
                                        onPressed: state.secondsRemaining > 0 ||
                                                state.isLoading
                                            ? null
                                            : _otpCubit.resendOtp,
                                        child: Text(
                                          state.secondsRemaining > 0
                                              ? 'Resend OTP in ${state.secondsRemaining}s'
                                              : 'Resend OTP',
                                        ),
                                      ),
                                    ],
                                  );
                                },
                              ),
                            FabricatorGuestAuthSheetStep.profile => Column(
                                key: const ValueKey('profile-step'),
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  TextField(
                                    controller: _fullNameController,
                                    textCapitalization:
                                        TextCapitalization.words,
                                    onChanged: (_) => setState(() {}),
                                    decoration: _inputDecoration(
                                      context: context,
                                      label: 'Full name',
                                      errorText: _attemptedProfileSubmit &&
                                              _fullNameController.text
                                                  .trim()
                                                  .isEmpty
                                          ? 'Please enter your full name.'
                                          : null,
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  DropdownButtonFormField<String>(
                                    initialValue: _selectedCity,
                                    items: _pakistanCities
                                        .map(
                                          (city) => DropdownMenuItem<String>(
                                            value: city,
                                            child: Text(city),
                                          ),
                                        )
                                        .toList(),
                                    onChanged: (value) {
                                      setState(() => _selectedCity = value);
                                    },
                                    decoration: _inputDecoration(
                                      context: context,
                                      label: 'City',
                                      errorText: _attemptedProfileSubmit &&
                                              (_selectedCity?.trim().isEmpty ??
                                                  true)
                                          ? 'Please select your city.'
                                          : null,
                                    ),
                                  ),
                                  if (_profileError.isNotEmpty) ...[
                                    const SizedBox(height: 12),
                                    Text(
                                      _profileError,
                                      style: const TextStyle(
                                        color: Color(0xFFD13E3E),
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 16),
                                  _buildTermsRow(),
                                  const SizedBox(height: 16),
                                  _buildPrimaryButton(
                                    label: 'Create account',
                                    enabled:
                                        _fullNameController.text.trim().isNotEmpty &&
                                        (_selectedCity?.trim().isNotEmpty ??
                                            false) &&
                                        _hasAcceptedTerms &&
                                        !_submittingProfile,
                                    loading: _submittingProfile,
                                    onTap: _submitProfile,
                                  ),
                                ],
                              ),
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
