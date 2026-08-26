import 'dart:async';

import 'package:app/core/di/injector.dart';
import 'package:app/core/router/app_router.dart';
import 'package:app/core/storage/local_storage_service.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/auth/application/usecases/complete_guest_fabricator_profile_usecase.dart';
import 'package:app/features/auth/domain/entities/fabricator_auth_access_state.dart';
import 'package:app/features/auth/domain/entities/fabricator_guest_profile_input.dart';
import 'package:app/features/auth/domain/usecases/load_auth_sign_up_draft_usecase.dart';
import 'package:app/features/auth/domain/usecases/load_pending_phone_verification_usecase.dart';
import 'package:app/features/auth/domain/usecases/reset_non_fabricator_auth_session_usecase.dart';
import 'package:app/features/auth/domain/usecases/save_auth_sign_up_draft_usecase.dart';
import 'package:app/features/auth/presentation/config/otp_channel_entry_options.dart';
import 'package:app/features/auth/presentation/cubit/otp_verification_cubit.dart';
import 'package:app/features/auth/presentation/cubit/phone_entry_cubit.dart';
import 'package:app/features/auth/presentation/widgets/fabricator_auth_gate.dart';
import 'package:app/features/auth/presentation/widgets/pakistan_phone_formatter.dart';
import 'package:app/shared/widgets/app_message_popup.dart';
import 'package:app/shared/widgets/phone_verification_status_dialog.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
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
  static const int _kOtpLength = 6;

  late final PhoneEntryCubit _phoneCubit = getIt<PhoneEntryCubit>();
  late final OtpVerificationCubit _otpCubit = getIt<OtpVerificationCubit>();
  late final LoadAuthSignUpDraftUseCase _loadDraft =
      getIt<LoadAuthSignUpDraftUseCase>();
  late final SaveAuthSignUpDraftUseCase _saveDraft =
      getIt<SaveAuthSignUpDraftUseCase>();
  late final LoadPendingPhoneVerificationUseCase _loadPendingPhoneVerification =
      getIt<LoadPendingPhoneVerificationUseCase>();
  late final ResetNonFabricatorAuthSessionUseCase
  _resetNonFabricatorAuthSession =
      getIt<ResetNonFabricatorAuthSessionUseCase>();
  late final CompleteGuestFabricatorProfileUseCase _completeGuestProfile =
      getIt<CompleteGuestFabricatorProfileUseCase>();

  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _otpController = TextEditingController();
  final TextEditingController _fullNameController = TextEditingController();
  final FocusNode _otpFocusNode = FocusNode();
  final PhoneVerificationDialogController _verificationDialog =
      PhoneVerificationDialogController();
  final PakistanPhoneFormatter _phoneFormatter = PakistanPhoneFormatter();

  FabricatorGuestAuthSheetStep _step = FabricatorGuestAuthSheetStep.phone;
  bool _hasAcceptedTerms = true;
  bool _attemptedProfileSubmit = false;
  bool _submittingProfile = false;
  String? _selectedCity;
  String? _verificationId;
  String? _sessionId;
  String _phoneNumber = '';
  String _otpChannel = 'whatsapp';
  int _otpCooldownSeconds = 60;
  bool _phoneFallbackUnlocked = false;
  String _profileError = '';

  bool get _isArchitect =>
      LocalStorageService.instance.selectedAuthRole == 'architect';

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
    _sessionId = pending?.sessionId;
    _otpChannel = pending?.channel ?? (_isArchitect ? 'phone' : 'whatsapp');
    _otpCooldownSeconds = pending?.cooldownSeconds ?? 60;
    _phoneFallbackUnlocked = pending?.phoneFallbackUnlocked ?? false;
    _step =
        _verificationId != null && _verificationId!.isNotEmpty ||
            (_sessionId != null && _sessionId!.isNotEmpty)
        ? FabricatorGuestAuthSheetStep.otp
        : FabricatorGuestAuthSheetStep.phone;
    _phoneCubit.initialize(
      restoredPendingPhoneAuth: false,
      initialPhoneNumber: _phoneController.text,
      allowGuestProfileCompletion: true,
    );
    _otpCubit.initialize(
      verificationId: _verificationId,
      sessionId: _sessionId,
      phoneNumber: _phoneNumber,
      fullNameOverride: draft.fullName,
      allowGuestProfileCompletion: true,
      channel: _otpChannel,
      cooldownSeconds: _otpCooldownSeconds,
      phoneFallbackUnlocked: _phoneFallbackUnlocked,
    );
    _otpController.addListener(_handleOtpVisualStateChanged);
    _otpFocusNode.addListener(_handleOtpVisualStateChanged);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _otpController.removeListener(_handleOtpVisualStateChanged);
    _otpFocusNode.removeListener(_handleOtpVisualStateChanged);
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

  Future<void> _handlePhoneState(
    BuildContext context,
    PhoneEntryState state,
  ) async {
    switch (state.status) {
      case PhoneEntryStatus.restoringPending:
        await _verificationDialog.showVerifying(
          context,
          message: _kInitialVerificationMessage,
        );
        break;
      case PhoneEntryStatus.requestingOtp:
        return;
      case PhoneEntryStatus.codeSent:
      case PhoneEntryStatus.restoredPending:
        final args = state.navigation?.arguments ?? const <String, dynamic>{};
        _verificationId = args['verificationId'] as String?;
        _sessionId = args['sessionId'] as String?;
        _phoneNumber = (args['phoneNumber'] as String?) ?? _phoneNumber;
        _otpChannel = (args['channel'] as String?) ?? _otpChannel;
        _otpCooldownSeconds =
            (args['cooldownSeconds'] as int?) ?? _otpCooldownSeconds;
        _phoneFallbackUnlocked =
            (args['phoneFallbackUnlocked'] as bool?) ?? _phoneFallbackUnlocked;
        _otpCubit.initialize(
          verificationId: _verificationId,
          sessionId: _sessionId,
          phoneNumber: _phoneNumber,
          fullNameOverride: _fullNameController.text.trim(),
          allowGuestProfileCompletion: true,
          channel: _otpChannel,
          cooldownSeconds: _otpCooldownSeconds,
          phoneFallbackUnlocked: _phoneFallbackUnlocked,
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

  Future<void> _handleOtpState(
    BuildContext context,
    OtpVerificationState state,
  ) async {
    switch (state.status) {
      case OtpVerificationStatus.resendInProgress:
        if (state.channel == 'phone') {
          await _verificationDialog.showVerifying(
            context,
            message: _kInitialVerificationMessage,
          );
        }
        return;
      case OtpVerificationStatus.resendSuccess:
        if (state.verificationId != null && state.verificationId!.isNotEmpty) {
          _verificationId = state.verificationId;
        }
        _sessionId = state.sessionId;
        _otpChannel = state.channel;
        _otpCooldownSeconds = state.cooldownSeconds;
        _phoneFallbackUnlocked = state.phoneFallbackUnlocked;
        await _verificationDialog.showSuccess(
          context,
          message: state.infoMessage ?? _otpSuccessMessage(state.channel),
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
          message:
              state.errorMessage ?? 'Verification failed. Please try again.',
        );
        _otpCubit.clearTransientState();
        return;
      case OtpVerificationStatus.idle:
      case OtpVerificationStatus.submitting:
        return;
    }
  }

  String _otpSuccessMessage(String channel) {
    return channel == 'whatsapp'
        ? 'A new OTP has been sent to your WhatsApp number.'
        : 'A new OTP has been sent to your phone.';
  }

  String _otpInstructionText() {
    final destination = _otpChannel == 'whatsapp'
        ? 'WhatsApp number'
        : 'phone number';
    if (_otpChannel == 'phone' && _phoneFallbackUnlocked) {
      return 'Enter the 6-digit code sent to your $destination. WhatsApp resend attempts are already used for this session.';
    }
    return 'Enter the 6-digit code sent to your $destination.';
  }

  String _resendButtonText(OtpVerificationState state) {
    if (state.secondsRemaining > 0) {
      final target = state.channel == 'whatsapp' ? 'WhatsApp' : 'phone';
      return 'Resend via $target in ${state.secondsRemaining}s';
    }
    return state.channel == 'whatsapp'
        ? 'Resend on WhatsApp'
        : 'Resend by phone';
  }

  Future<void> _handleVerifiedNavigation(
    dynamic navigation,
    String successMessage,
  ) async {
    if (navigation == null) {
      return;
    }
    if (_isArchitect) {
      await _completeArchitectAuthentication(navigation, successMessage);
      return;
    }
    if (navigation.requiresGuestProfileCompletion == true) {
      if (navigation.routeName == AppRouter.fabricatorVerification) {
        if (!mounted) return;
        await _verificationDialog.showSuccess(context, message: successMessage);
        await Future<void>.delayed(_kSuccessDelay);
        if (!mounted) return;
        await _verificationDialog.dismiss();
        if (!mounted) return;
        context.pop(true);
        if (!widget.hostContext.mounted) return;
        widget.hostContext.goNamed(
          AppRouter.fabricatorVerification,
          extra: navigation.arguments,
        );
        return;
      }
      if (!mounted) return;
      setState(() {
        _step = FabricatorGuestAuthSheetStep.profile;
        _profileError = '';
        _attemptedProfileSubmit = false;
      });
      return;
    }

    final accessState = await FabricatorAuthGate.currentAccessState();
    if (accessState == FabricatorAuthAccessState.guest) {
      await _resetNonFabricatorAuthSession();
      if (!mounted) return;
      await _verificationDialog.showFailure(
        context,
        title: 'Use a fabricator account',
        message:
            'This phone sign-in resolved to a non-fabricator account. Please continue with the phone number linked to your fabricator profile.',
      );
      _otpCubit.clearTransientState();
      if (!mounted) return;
      setState(() {
        _step = FabricatorGuestAuthSheetStep.phone;
      });
      return;
    }
    if (!mounted) return;
    await _verificationDialog.showSuccess(context, message: successMessage);
    await Future<void>.delayed(_kSuccessDelay);
    if (!mounted) return;
    await _verificationDialog.dismiss();
    if (!mounted) return;
    context.pop(true);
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

  Future<void> _completeArchitectAuthentication(
    dynamic navigation,
    String successMessage,
  ) async {
    if (!mounted) return;
    await _verificationDialog.showSuccess(context, message: successMessage);
    await Future<void>.delayed(_kSuccessDelay);
    if (!mounted) return;
    await _verificationDialog.dismiss();
    if (!mounted) return;
    context.pop(true);
    if (!widget.hostContext.mounted) return;

    final routeName = navigation.routeName?.toString() ?? '';
    final requiresNextStep = navigation.requiresGuestProfileCompletion == true;
    if (requiresNextStep && routeName.isNotEmpty) {
      widget.hostContext.goNamed(routeName, extra: navigation.arguments);
      return;
    }
    if (!widget.resumeInline) {
      widget.hostContext.goNamed(
        routeName.isEmpty ? AppRouter.architectWorkspace : routeName,
        extra: navigation.arguments,
      );
    }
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
      await _verificationDialog.showSuccess(
        context,
        message:
            'Your fabricator account is ready. Complete verification to unlock protected actions.',
      );
      await Future<void>.delayed(_kSuccessDelay);
      if (!mounted) return;
      await _verificationDialog.dismiss();
      if (!mounted) return;
      context.pop(true);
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
      context.pop(false);
      return;
    }
    if (_step == FabricatorGuestAuthSheetStep.profile) {
      return;
    }
    setState(() {
      _step = FabricatorGuestAuthSheetStep.phone;
    });
  }

  void _handleOtpVisualStateChanged() {
    if (!mounted) return;
    setState(() {});
  }

  InputDecoration _sheetInputDecoration({
    required BuildContext context,
    required String label,
    String? errorText,
    Widget? prefixIcon,
    Widget? suffixIcon,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final borderColor = isDark ? AppColors.darkBorder : const Color(0xFFD7D7D7);
    return InputDecoration(
      labelText: label,
      errorText: errorText,
      filled: true,
      fillColor: isDark ? AppColors.darkSurface : Colors.white,
      prefixIcon: prefixIcon,
      suffixIcon: suffixIcon,
      labelStyle: TextStyle(
        color: isDark ? AppColors.darkMutedText : const Color(0xFF66707A),
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: borderColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: borderColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Color(0xFF4C8F70), width: 1.3),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Color(0xFFD13E3E)),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Color(0xFFD13E3E), width: 1.3),
      ),
    );
  }

  Future<void> _focusOtpField() async {
    if (_otpFocusNode.hasFocus) return;
    await Future<void>.delayed(Duration.zero);
    if (!mounted) return;
    _otpFocusNode.requestFocus();
  }

  String _formatPhoneDigits(String rawDigits) {
    final digits = rawDigits.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return '';
    if (digits.length <= 3) return digits;
    if (digits.length <= 7) {
      return '${digits.substring(0, 3)}-${digits.substring(3)}';
    }
    final limited = digits.length > 10 ? digits.substring(0, 10) : digits;
    return '${limited.substring(0, 3)}-${limited.substring(3, 7)}-${limited.substring(7)}';
  }

  Widget _buildTermsRow({bool compact = false}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Checkbox(
          value: _hasAcceptedTerms,
          activeColor: const Color(0xFF4C8F70),
          visualDensity: compact
              ? VisualDensity.compact
              : VisualDensity.standard,
          materialTapTargetSize: compact
              ? MaterialTapTargetSize.shrinkWrap
              : MaterialTapTargetSize.padded,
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
                          message:
                              'Terms and Privacy screens will be linked here.',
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
                          message:
                              'Terms and Privacy screens will be linked here.',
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
    Widget? icon,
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
                  : Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (icon != null) ...[
                              icon,
                              const SizedBox(width: 8),
                            ],
                            Text(
                              label,
                              maxLines: 1,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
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

  Widget _buildWhatsappIcon({double size = 20, Color color = Colors.white}) {
    return SvgPicture.asset(
      'assets/images/whatsapp_otp.svg',
      width: size,
      height: size,
      colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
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
                            _otpInstructionText(),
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
                            FabricatorGuestAuthSheetStep.phone =>
                              BlocBuilder<PhoneEntryCubit, PhoneEntryState>(
                                builder: (context, state) {
                                  final canSend =
                                      state.phoneDigits.length == 10 &&
                                      _hasAcceptedTerms &&
                                      !state.isBusy;
                                  if (_phoneController.text !=
                                      state.phoneDigits) {
                                    _phoneController.value = TextEditingValue(
                                      text: _formatPhoneDigits(
                                        state.phoneDigits,
                                      ),
                                      selection: TextSelection.collapsed(
                                        offset: _formatPhoneDigits(
                                          state.phoneDigits,
                                        ).length,
                                      ),
                                    );
                                  }
                                  return Column(
                                    key: const ValueKey('phone-step'),
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      TextField(
                                        controller: _phoneController,
                                        keyboardType: TextInputType.phone,
                                        inputFormatters: <TextInputFormatter>[
                                          _phoneFormatter,
                                        ],
                                        onChanged: (value) {
                                          _phoneCubit.updatePhoneInput(
                                            value.replaceAll(RegExp(r'\D'), ''),
                                          );
                                          setState(() {});
                                        },
                                        decoration: _sheetInputDecoration(
                                          context: context,
                                          label: 'Phone number',
                                          prefixIcon: Padding(
                                            padding:
                                                const EdgeInsetsDirectional.only(
                                                  start: 16,
                                                  end: 10,
                                                ),
                                            child: Center(
                                              widthFactor: 1,
                                              child: Text(
                                                '+92',
                                                style: TextStyle(
                                                  color: isDark
                                                      ? AppColors.darkText
                                                      : const Color(0xFF252233),
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 12),
                                      _buildTermsRow(compact: true),
                                      const SizedBox(height: 14),
                                      if (!_isArchitect &&
                                          OtpChannelEntryOptions
                                              .showWhatsappButton &&
                                          OtpChannelEntryOptions
                                              .showPhoneButton)
                                        Row(
                                          children: [
                                            Expanded(
                                              child: _buildPrimaryButton(
                                                label: 'Send OTP',
                                                enabled:
                                                    canSend &&
                                                    OtpChannelEntryOptions
                                                        .enableWhatsappOtp,
                                                loading:
                                                    state.status ==
                                                        PhoneEntryStatus
                                                            .requestingOtp &&
                                                    state.requestedChannel ==
                                                        'whatsapp',
                                                onTap: () {
                                                  _phoneCubit.setAgreed(
                                                    _hasAcceptedTerms,
                                                  );
                                                  _phoneCubit.sendOtpForChannel(
                                                    'whatsapp',
                                                  );
                                                },
                                                icon: _buildWhatsappIcon(),
                                              ),
                                            ),
                                            const SizedBox(width: 10),
                                            Expanded(
                                              child: _buildPrimaryButton(
                                                label: 'Send Phone OTP',
                                                enabled:
                                                    canSend &&
                                                    OtpChannelEntryOptions
                                                        .enablePhoneOtp,
                                                loading:
                                                    state.status ==
                                                        PhoneEntryStatus
                                                            .requestingOtp &&
                                                    state.requestedChannel ==
                                                        'phone',
                                                onTap: () {
                                                  _phoneCubit.setAgreed(
                                                    _hasAcceptedTerms,
                                                  );
                                                  _phoneCubit.sendOtpForChannel(
                                                    'phone',
                                                  );
                                                },
                                              ),
                                            ),
                                          ],
                                        )
                                      else ...[
                                        if (!_isArchitect &&
                                            OtpChannelEntryOptions
                                                .showWhatsappButton)
                                          _buildPrimaryButton(
                                            label: 'Send OTP',
                                            enabled:
                                                canSend &&
                                                OtpChannelEntryOptions
                                                    .enableWhatsappOtp,
                                            loading:
                                                state.status ==
                                                    PhoneEntryStatus
                                                        .requestingOtp &&
                                                state.requestedChannel ==
                                                    'whatsapp',
                                            onTap: () {
                                              _phoneCubit.setAgreed(
                                                _hasAcceptedTerms,
                                              );
                                              _phoneCubit.sendOtpForChannel(
                                                'whatsapp',
                                              );
                                            },
                                            icon: _buildWhatsappIcon(),
                                          ),
                                        if (_isArchitect ||
                                            OtpChannelEntryOptions
                                                .showPhoneButton)
                                          _buildPrimaryButton(
                                            label: _isArchitect
                                                ? 'Send OTP'
                                                : 'Send Phone OTP',
                                            enabled:
                                                canSend &&
                                                (_isArchitect ||
                                                    OtpChannelEntryOptions
                                                        .enablePhoneOtp),
                                            loading:
                                                state.status ==
                                                    PhoneEntryStatus
                                                        .requestingOtp &&
                                                state.requestedChannel ==
                                                    'phone',
                                            onTap: () {
                                              _phoneCubit.setAgreed(
                                                _hasAcceptedTerms,
                                              );
                                              _phoneCubit.sendOtpForChannel(
                                                'phone',
                                              );
                                            },
                                          ),
                                      ],
                                    ],
                                  );
                                },
                              ),
                            FabricatorGuestAuthSheetStep.otp =>
                              BlocBuilder<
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
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      GestureDetector(
                                        onTap: () {
                                          unawaited(_focusOtpField());
                                        },
                                        behavior: HitTestBehavior.opaque,
                                        child: Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: List.generate(_kOtpLength, (
                                            index,
                                          ) {
                                            final otp = _otpController.text;
                                            final char = index < otp.length
                                                ? otp[index]
                                                : '';
                                            final filled = char.isNotEmpty;
                                            final hasError =
                                                (state.errorMessage ?? '')
                                                    .isNotEmpty;
                                            final showCaret =
                                                _otpFocusNode.hasFocus &&
                                                index == otp.length &&
                                                !filled;
                                            return Container(
                                              width: 46,
                                              height: 54,
                                              alignment: Alignment.center,
                                              decoration: BoxDecoration(
                                                color: isDark
                                                    ? AppColors.darkSurface
                                                    : const Color(0xFFF8FBF9),
                                                borderRadius:
                                                    BorderRadius.circular(14),
                                                border: Border.all(
                                                  color: hasError
                                                      ? const Color(0xFFD13E3E)
                                                      : filled
                                                      ? const Color(0xFF4C8F70)
                                                      : (isDark
                                                            ? AppColors
                                                                  .darkBorder
                                                            : const Color(
                                                                0xFFD7D7D7,
                                                              )),
                                                ),
                                              ),
                                              child: char.isNotEmpty
                                                  ? Text(
                                                      char,
                                                      style: TextStyle(
                                                        color: isDark
                                                            ? AppColors.darkText
                                                            : const Color(
                                                                0xFF252233,
                                                              ),
                                                        fontWeight:
                                                            FontWeight.w700,
                                                        fontSize: 20,
                                                      ),
                                                    )
                                                  : showCaret
                                                  ? Container(
                                                      width: 2,
                                                      height: 20,
                                                      color: const Color(
                                                        0xFF4C8F70,
                                                      ),
                                                    )
                                                  : null,
                                            );
                                          }),
                                        ),
                                      ),
                                      SizedBox(
                                        width: 0,
                                        height: 0,
                                        child: Opacity(
                                          opacity: 0,
                                          child: TextField(
                                            controller: _otpController,
                                            focusNode: _otpFocusNode,
                                            autofocus: false,
                                            keyboardType: TextInputType.number,
                                            textInputAction:
                                                TextInputAction.done,
                                            autofillHints: const [
                                              AutofillHints.oneTimeCode,
                                            ],
                                            inputFormatters: [
                                              FilteringTextInputFormatter
                                                  .digitsOnly,
                                              LengthLimitingTextInputFormatter(
                                                6,
                                              ),
                                            ],
                                            enableInteractiveSelection: false,
                                            onChanged: _otpCubit.updateOtpCode,
                                            decoration: const InputDecoration(
                                              isCollapsed: true,
                                              border: InputBorder.none,
                                              contentPadding: EdgeInsets.zero,
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 12),
                                      if ((state.errorMessage ?? '').isNotEmpty)
                                        Text(
                                          state.errorMessage!,
                                          style: const TextStyle(
                                            color: Color(0xFFD13E3E),
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      const SizedBox(height: 16),
                                      _buildPrimaryButton(
                                        label: 'Verify OTP',
                                        enabled: state.canConfirm,
                                        loading: state.isLoading,
                                        onTap: _otpCubit.verifyOtp,
                                      ),
                                      const SizedBox(height: 8),
                                      TextButton(
                                        onPressed:
                                            state.secondsRemaining > 0 ||
                                                state.isLoading
                                            ? null
                                            : _otpCubit.resendOtp,
                                        child: Text(_resendButtonText(state)),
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
                                  textCapitalization: TextCapitalization.words,
                                  onChanged: (_) => setState(() {}),
                                  decoration: _sheetInputDecoration(
                                    context: context,
                                    label: 'Full name',
                                    errorText:
                                        _attemptedProfileSubmit &&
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
                                  decoration: _sheetInputDecoration(
                                    context: context,
                                    label: 'City',
                                    errorText:
                                        _attemptedProfileSubmit &&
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
                                      _fullNameController.text
                                          .trim()
                                          .isNotEmpty &&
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
