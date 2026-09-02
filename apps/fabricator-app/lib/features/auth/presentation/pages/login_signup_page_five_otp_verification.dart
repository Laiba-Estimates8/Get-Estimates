import 'dart:async';

import 'package:app/core/di/injector.dart';
import 'package:app/core/navigation/route_args.dart';
import 'package:app/core/router/app_router.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/auth/application/usecases/resolve_otp_verification_route_context_usecase.dart';
import 'package:app/features/auth/application/support/otp_auth_error_messages.dart';
import 'package:app/features/auth/domain/entities/otp_auth_failure.dart';
import 'package:app/features/auth/domain/usecases/clear_pending_phone_verification_usecase.dart';
import 'package:app/features/auth/domain/usecases/load_auth_sign_up_draft_usecase.dart';
import 'package:app/features/auth/presentation/cubit/otp_verification_cubit.dart';
import 'package:app/shared/widgets/phone_verification_status_dialog.dart';
import 'package:app/shared/widgets/responsive_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

class LoginSignupPageFiveOtpVerification extends StatefulWidget {
  const LoginSignupPageFiveOtpVerification({super.key});

  @override
  State<LoginSignupPageFiveOtpVerification> createState() =>
      _LoginSignupPageFiveOtpVerificationState();
}

class _LoginSignupPageFiveOtpVerificationState
    extends State<LoginSignupPageFiveOtpVerification>
    with WidgetsBindingObserver {
  late final LoadAuthSignUpDraftUseCase _loadDraft =
      getIt<LoadAuthSignUpDraftUseCase>();
  late final ResolveOtpVerificationRouteContextUseCase _resolveRouteContext =
      getIt<ResolveOtpVerificationRouteContextUseCase>();
  late final OtpVerificationCubit _otpVerificationCubit =
      getIt<OtpVerificationCubit>();
  late final ClearPendingPhoneVerificationUseCase
  _clearPendingPhoneVerification =
      getIt<ClearPendingPhoneVerificationUseCase>();
  final PhoneVerificationDialogController _verificationDialog =
      PhoneVerificationDialogController();
  static const _designWidth = 375.0;
  static const _designHeight = 812.0;
  static const _otpLength = 6;
  static const _kVerificationSuccessDelay = Duration(milliseconds: 1200);

  final _otpController = TextEditingController();
  final _otpFocusNode = FocusNode();

  String? _verificationId;
  String? _sessionId;
  String _phoneNumber = '';
  String _flow = 'phone-signup';
  bool _routeArgsRead = false;
  String _routeFullName = '';
  String _channel = 'whatsapp';
  int _cooldownSeconds = 60;
  bool _phoneFallbackUnlocked = false;
  String _deliveryNotice = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_routeArgsRead) return;
    _routeArgsRead = true;
    final routeContext = _resolveRouteContext(RouteArgs.fromContext(context));
    _verificationId = routeContext.verificationId;
    _sessionId = routeContext.sessionId;
    _phoneNumber = routeContext.phoneNumber;
    _flow = routeContext.flow;
    _routeFullName = routeContext.fullName;
    _channel = 'whatsapp';
    _cooldownSeconds = routeContext.cooldownSeconds;
    _phoneFallbackUnlocked = false;
    _deliveryNotice = routeContext.restoredPending
        ? 'Enter the code previously sent to ${_maskedPhoneNumber(_phoneNumber)}.'
        : 'WhatsApp code sent to ${_maskedPhoneNumber(_phoneNumber)}.';
    _otpVerificationCubit.initialize(
      verificationId: _verificationId,
      sessionId: _sessionId,
      phoneNumber: _phoneNumber,
      flow: _flow,
      fullNameOverride: _routeFullName,
      channel: 'whatsapp',
      cooldownSeconds: _cooldownSeconds,
      phoneFallbackUnlocked: _phoneFallbackUnlocked,
    );
    _otpController.addListener(_onOtpTextChanged);
    _otpFocusNode.addListener(_onOtpFocusChanged);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _otpController.removeListener(_onOtpTextChanged);
    _otpFocusNode.removeListener(_onOtpFocusChanged);
    _otpController.dispose();
    _otpFocusNode.dispose();
    _verificationDialog.disposeController();
    unawaited(_otpVerificationCubit.close());
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        mounted &&
        _verificationDialog.needsRestore) {
      unawaited(_verificationDialog.ensureVisible(context));
    }
  }

  String _resolvedSignupFullName() {
    if (_routeFullName.isNotEmpty) return _routeFullName;
    return _loadDraft().fullName.trim();
  }

  void _onOtpTextChanged() {
    final raw = _otpController.text;
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits != raw || digits.length > _otpLength) {
      final limited = digits.length > _otpLength
          ? digits.substring(0, _otpLength)
          : digits;
      _otpController.value = TextEditingValue(
        text: limited,
        selection: TextSelection.collapsed(offset: limited.length),
      );
    }
    _otpVerificationCubit.updateOtpCode(_otpController.text);
  }

  void _onOtpFocusChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _verifyOtp() async {
    await _otpVerificationCubit.verifyOtp();
  }

  Future<void> _resendOtp() async {
    _otpController.clear();
    if (!_otpFocusNode.hasFocus) {
      _otpFocusNode.requestFocus();
    }
    _otpVerificationCubit.clearTransientState();
    _routeFullName = _resolvedSignupFullName();
    _otpVerificationCubit.initialize(
      verificationId: _verificationId,
      sessionId: _sessionId,
      phoneNumber: _phoneNumber,
      flow: _flow,
      fullNameOverride: _routeFullName,
      channel: _channel,
      cooldownSeconds: _cooldownSeconds,
      phoneFallbackUnlocked: _phoneFallbackUnlocked,
    );
    await _otpVerificationCubit.resendOtp();
  }

  Future<void> _editPhoneNumber() async {
    try {
      await _clearPendingPhoneVerification();
    } catch (_) {
      // The abandoned session must not remain active in memory if cache cleanup fails.
    }
    _otpVerificationCubit.abandonSession();
    _otpController.clear();
    if (!mounted) return;
    if (context.canPop()) {
      context.pop();
      return;
    }
    context.goNamed(
      AppRouter.loginSignupFourPhoneNumber,
      extra: {'flow': _flow},
    );
  }

  String _maskedPhoneNumber(String phoneNumber) {
    final digits = phoneNumber.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 4) return 'your WhatsApp number';
    return '+92 ••• ••• ${digits.substring(digits.length - 4)}';
  }

  Future<void> _showVerificationFailure({
    required String message,
    required OtpAuthFailureReason? reason,
  }) async {
    if (!mounted) return;
    await _verificationDialog.showFailure(
      context,
      title: otpAuthFailureTitle(reason),
      message: message,
      onRetry: () async {
        if (!mounted) return;
        await _resendOtp();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _otpVerificationCubit,
      child: BlocConsumer<OtpVerificationCubit, OtpVerificationState>(
        listener: (context, state) async {
          switch (state.status) {
            case OtpVerificationStatus.resendInProgress:
              await _verificationDialog.showVerifying(
                context,
                title: 'Sending your WhatsApp code...',
                message:
                    'Please wait while we send a verification code to your WhatsApp number.',
              );
              break;
            case OtpVerificationStatus.success:
              final navigation = state.navigation;
              if (navigation != null) {
                await Future<void>.delayed(_kVerificationSuccessDelay);
                if (!context.mounted) return;
                _otpVerificationCubit.clearTransientState();
                context.goNamed(
                  navigation.routeName,
                  extra: navigation.arguments,
                );
              }
              break;
            case OtpVerificationStatus.resendSuccess:
              if (state.verificationId != null) {
                _verificationId = state.verificationId;
              }
              _sessionId = state.sessionId;
              _channel = 'whatsapp';
              _cooldownSeconds = state.cooldownSeconds;
              _phoneFallbackUnlocked = false;
              final infoMessage = state.infoMessage;
              if (infoMessage != null) {
                await _verificationDialog.dismiss();
                if (!mounted) return;
                setState(() {
                  _deliveryNotice = 'A new WhatsApp code was sent.';
                });
                _otpVerificationCubit.clearTransientState();
              }
              break;
            case OtpVerificationStatus.failure:
              if (!_otpFocusNode.hasFocus) _otpFocusNode.requestFocus();
              break;
            case OtpVerificationStatus.resendFailure:
              final error = state.errorMessage ?? state.infoMessage;
              if (error == null || error.isEmpty) break;
              await _showVerificationFailure(
                message: error,
                reason: state.failureReason,
              );
              if (!context.mounted) return;
              _otpVerificationCubit.clearTransientState();
              break;
            case OtpVerificationStatus.idle:
            case OtpVerificationStatus.submitting:
              break;
          }
        },
        builder: (context, state) {
          if (_otpController.text != state.otpCode) {
            _otpController.value = TextEditingValue(
              text: state.otpCode,
              selection: TextSelection.collapsed(offset: state.otpCode.length),
            );
          }
          final isDark = Theme.of(context).brightness == Brightness.dark;
          final maskedPhone = state.phoneNumber.length > 5
              ? '${state.phoneNumber.substring(0, state.phoneNumber.length - 4)}****'
              : state.phoneNumber;
          final isLoading = state.isLoading;
          final errorMessage = state.errorMessage ?? '';
          final verificationSuccessful =
              state.status == OtpVerificationStatus.success;
          final verificationFailed =
              state.status == OtpVerificationStatus.failure;

          return ResponsivePage(
            designWidth: _designWidth,
            designHeight: _designHeight,
            statusBarForegroundColor: Colors.white,
            backgroundColor: isDark
                ? AppColors.darkBackground
                : const Color(0xFFF0F5F3),
            builder: (context, data) {
              final useTabletPhotoFit = data.width >= 700;
              final bottomSafeInset = data.bottomOffset;
              final contentWidth = data.width >= 700
                  ? (data.width * 0.5).clamp(300.0, 460.0)
                  : (data.width * 0.88).clamp(300.0, 460.0);
              final horizontalInset = (data.width - contentWidth) / 2;
              final otpBoxSize = data.sr(48).clamp(40.0, 54.0);
              final buttonHeight = data.sy(44).clamp(38.0, 44.0);
              const buttonBottomGap = 10.0;
              final contentTopInset = data.sy(34).clamp(24.0, 44.0);
              final confirmBottom = bottomSafeInset + buttonBottomGap;

              return ListenableBuilder(
                listenable: _otpController,
                builder: (context, _) {
                  final otp = _otpController.text;
                  final canConfirm = state.canConfirm;

                  return GestureDetector(
                    onTap: () => FocusScope.of(context).unfocus(),
                    child: SizedBox.expand(
                      child: Stack(
                        children: [
                          if (useTabletPhotoFit)
                            Positioned.fill(
                              child: Image.asset(
                                'assets/images/ls_page_4_bg.png',
                                fit: BoxFit.cover,
                                alignment: Alignment.center,
                              ),
                            )
                          else
                            const Positioned.fill(
                              child: ColoredBox(color: Color(0xFFF0F5F3)),
                            ),
                          Positioned.fill(
                            child: Image.asset(
                              useTabletPhotoFit
                                  ? 'assets/images/ls_page_1_overlay.png'
                                  : 'assets/images/ls_page_4_bg.png',
                              fit: BoxFit.cover,
                              alignment: Alignment.center,
                            ),
                          ),
                          if (isDark)
                            const Positioned.fill(
                              child: IgnorePointer(
                                child: ColoredBox(color: Color(0x42000000)),
                              ),
                            ),
                          Padding(
                            padding: EdgeInsets.fromLTRB(
                              horizontalInset,
                              data.sy(12) + contentTopInset,
                              horizontalInset,
                              0,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SizedBox(
                                  width: data.sr(30).clamp(26.0, 30.0),
                                  height: data.sr(30).clamp(26.0, 30.0),
                                  child: DecoratedBox(
                                    decoration: const BoxDecoration(
                                      color: Color(0x33FFFFFF),
                                      shape: BoxShape.circle,
                                    ),
                                    child: IconButton(
                                      padding: EdgeInsets.zero,
                                      splashRadius: data
                                          .sr(16)
                                          .clamp(12.0, 16.0),
                                      icon: Icon(
                                        Icons.arrow_back_ios_new_rounded,
                                        color: Colors.white,
                                        size: data.sr(13).clamp(11.0, 13.0),
                                      ),
                                      onPressed: _editPhoneNumber,
                                    ),
                                  ),
                                ),
                                SizedBox(height: data.sy(20)),
                                Text(
                                  'Verify Your OTP',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600,
                                    fontSize: data.sp(28).clamp(20.0, 28.0),
                                  ),
                                ),
                                SizedBox(height: data.sy(6)),
                                Text(
                                  maskedPhone.isNotEmpty
                                      ? 'Enter the 6-digit code sent to $maskedPhone'
                                      : 'Enter the 6-digit code sent to your WhatsApp number',
                                  style: TextStyle(
                                    color: const Color(0xFFF4F6F5),
                                    fontWeight: FontWeight.w400,
                                    fontSize: data.sp(12).clamp(10.0, 12.0),
                                    height: 1.3,
                                  ),
                                ),
                                if (_deliveryNotice.isNotEmpty) ...[
                                  SizedBox(height: data.sy(14)),
                                  Container(
                                    width: double.infinity,
                                    padding: EdgeInsets.symmetric(
                                      horizontal: data.sx(12),
                                      vertical: data.sy(9),
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(
                                        0xFF1D8B5C,
                                      ).withValues(alpha: 0.16),
                                      borderRadius: BorderRadius.circular(
                                        data.sr(12),
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          Icons.check_circle_rounded,
                                          color: const Color(0xFF8FE2BC),
                                          size: data.sr(17),
                                        ),
                                        SizedBox(width: data.sx(8)),
                                        Expanded(
                                          child: Text(
                                            _deliveryNotice,
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.w600,
                                              fontSize: data
                                                  .sp(11.5)
                                                  .clamp(10.5, 12.0),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                                SizedBox(height: data.sy(24)),
                                GestureDetector(
                                  onTap: () => _otpFocusNode.requestFocus(),
                                  behavior: HitTestBehavior.opaque,
                                  child: SizedBox(
                                    height: otpBoxSize,
                                    child: Stack(
                                      alignment: Alignment.center,
                                      children: [
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: List.generate(_otpLength, (
                                            index,
                                          ) {
                                            final char = index < otp.length
                                                ? otp[index]
                                                : '';
                                            final filled = char.isNotEmpty;
                                            final hasError =
                                                errorMessage.isNotEmpty;
                                            final showCaret =
                                                _otpFocusNode.hasFocus &&
                                                index == otp.length;
                                            return SizedBox(
                                              width: otpBoxSize,
                                              height: otpBoxSize,
                                              child: AnimatedContainer(
                                                duration: Duration(
                                                  milliseconds:
                                                      180 + (index * 90),
                                                ),
                                                curve: Curves.easeOutCubic,
                                                decoration: BoxDecoration(
                                                  color: isDark
                                                      ? AppColors.darkSurface
                                                            .withValues(
                                                              alpha: 0.75,
                                                            )
                                                      : Colors.white.withValues(
                                                          alpha: 0.1,
                                                        ),
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                        data.sr(8),
                                                      ),
                                                  border: Border.all(
                                                    color:
                                                        verificationSuccessful
                                                        ? const Color(
                                                            0xFF22A06B,
                                                          )
                                                        : verificationFailed ||
                                                              hasError
                                                        ? const Color(
                                                            0xFFFF6B6B,
                                                          )
                                                        : filled
                                                        ? (isDark
                                                              ? AppColors
                                                                    .darkText
                                                              : const Color(
                                                                  0xFFCFD6D2,
                                                                ))
                                                        : (isDark
                                                              ? AppColors
                                                                    .darkBorder
                                                              : const Color(
                                                                  0xFFE5E8EC,
                                                                )),
                                                    width: hasError ? 1.5 : 1.0,
                                                  ),
                                                ),
                                                alignment: Alignment.center,
                                                child: char.isNotEmpty
                                                    ? Text(
                                                        char,
                                                        style: TextStyle(
                                                          color: isDark
                                                              ? AppColors
                                                                    .darkText
                                                              : const Color(
                                                                  0xFF3D444F,
                                                                ),
                                                          fontWeight:
                                                              FontWeight.w600,
                                                          fontSize: data
                                                              .sp(20)
                                                              .clamp(
                                                                16.0,
                                                                20.0,
                                                              ),
                                                        ),
                                                      )
                                                    : showCaret
                                                    ? Container(
                                                        width: 2,
                                                        height: data
                                                            .sy(22)
                                                            .clamp(18.0, 22.0),
                                                        color: const Color(
                                                          0xFF4C8F70,
                                                        ),
                                                      )
                                                    : const SizedBox.shrink(),
                                              ),
                                            );
                                          }),
                                        ),
                                        Positioned(
                                          left: -1000,
                                          top: 0,
                                          width: 1,
                                          height: 1,
                                          child: Opacity(
                                            opacity: 0,
                                            child: TextField(
                                              controller: _otpController,
                                              focusNode: _otpFocusNode,
                                              keyboardType:
                                                  TextInputType.number,
                                              textInputAction:
                                                  TextInputAction.done,
                                              autofillHints: const [
                                                AutofillHints.oneTimeCode,
                                              ],
                                              inputFormatters: [
                                                FilteringTextInputFormatter
                                                    .digitsOnly,
                                                LengthLimitingTextInputFormatter(
                                                  _otpLength,
                                                ),
                                              ],
                                              style: const TextStyle(
                                                color: Colors.transparent,
                                                fontSize: 1,
                                                height: 0.01,
                                              ),
                                              cursorColor: Colors.transparent,
                                              showCursor: false,
                                              decoration: const InputDecoration(
                                                border: InputBorder.none,
                                                counterText: '',
                                                isCollapsed: true,
                                                contentPadding: EdgeInsets.zero,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                SizedBox(height: data.sy(10).clamp(8.0, 12.0)),
                                if (verificationSuccessful ||
                                    verificationFailed)
                                  Padding(
                                    padding: EdgeInsets.only(
                                      bottom: data.sy(4),
                                    ),
                                    child: Text(
                                      verificationSuccessful
                                          ? 'Verification Successful'
                                          : 'Verification Unsuccessful, Try again',
                                      style: TextStyle(
                                        color: verificationSuccessful
                                            ? const Color(0xFF8FE2BC)
                                            : const Color(0xFFFF8A80),
                                        fontSize: data.sp(11).clamp(10.0, 12.0),
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: isLoading && state.secondsRemaining > 0
                                      ? const SizedBox.shrink()
                                      : state.secondsRemaining > 0
                                      ? Text(
                                          'Resend in ${state.secondsRemaining}s',
                                          style: TextStyle(
                                            color: const Color(0xFFE8ECEA),
                                            fontWeight: FontWeight.w400,
                                            fontSize: data
                                                .sp(10)
                                                .clamp(9.0, 11.0),
                                          ),
                                        )
                                      : TextButton(
                                          onPressed: isLoading
                                              ? null
                                              : _resendOtp,
                                          style: TextButton.styleFrom(
                                            padding: EdgeInsets.zero,
                                            minimumSize: Size.zero,
                                            tapTargetSize: MaterialTapTargetSize
                                                .shrinkWrap,
                                          ),
                                          child: Text(
                                            'Resend OTP',
                                            style: TextStyle(
                                              color: const Color(0xFFFFFFFF),
                                              fontWeight: FontWeight.w600,
                                              fontSize: data
                                                  .sp(11)
                                                  .clamp(9.0, 11.0),
                                            ),
                                          ),
                                        ),
                                ),
                              ],
                            ),
                          ),
                          Positioned(
                            left: horizontalInset,
                            right: horizontalInset,
                            bottom: confirmBottom,
                            child: SizedBox(
                              width: double.infinity,
                              height: buttonHeight,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: canConfirm
                                      ? (isDark
                                            ? AppColors.darkSurface
                                            : Colors.white)
                                      : (isDark
                                            ? AppColors.darkSurface.withValues(
                                                alpha: 0.5,
                                              )
                                            : Colors.white.withValues(
                                                alpha: 0.5,
                                              )),
                                  borderRadius: BorderRadius.circular(
                                    data.sr(8),
                                  ),
                                ),
                                child: Material(
                                  color: Colors.transparent,
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(
                                      data.sr(8),
                                    ),
                                    onTap: canConfirm ? _verifyOtp : null,
                                    child: Center(
                                      child: isLoading
                                          ? const SizedBox(
                                              width: 22,
                                              height: 22,
                                              child: CircularProgressIndicator(
                                                color: Color(0xFF4C8F70),
                                                strokeWidth: 2.5,
                                              ),
                                            )
                                          : Text(
                                              'Confirm',
                                              style: TextStyle(
                                                color: canConfirm
                                                    ? (isDark
                                                          ? AppColors.darkText
                                                          : const Color(
                                                              0xFF1F242C,
                                                            ))
                                                    : (isDark
                                                          ? AppColors
                                                                .darkMutedText
                                                          : const Color(
                                                              0xFF8A9199,
                                                            )),
                                                fontWeight: FontWeight.w600,
                                                fontSize: data
                                                    .sp(14)
                                                    .clamp(12.0, 14.0),
                                              ),
                                            ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
