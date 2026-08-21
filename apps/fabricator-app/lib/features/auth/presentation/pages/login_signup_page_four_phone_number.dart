import 'dart:async' show unawaited;

import 'package:app/core/di/injector.dart';
import 'package:app/core/navigation/route_args.dart';
import 'package:app/core/router/app_router.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/auth/application/usecases/resolve_phone_entry_route_context_usecase.dart';
import 'package:app/features/auth/domain/usecases/load_auth_sign_up_draft_usecase.dart';
import 'package:app/features/auth/domain/entities/auth_sign_up_draft.dart';
import 'package:app/features/auth/presentation/config/otp_channel_entry_options.dart';
import 'package:app/features/auth/presentation/cubit/phone_entry_cubit.dart';
import 'package:app/shared/widgets/phone_verification_status_dialog.dart';
import 'package:app/shared/widgets/responsive_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

class LoginSignupPageFourPhoneNumber extends StatefulWidget {
  const LoginSignupPageFourPhoneNumber({super.key});

  @override
  State<LoginSignupPageFourPhoneNumber> createState() =>
      _LoginSignupPageFourPhoneNumberState();
}

class _LoginSignupPageFourPhoneNumberState
    extends State<LoginSignupPageFourPhoneNumber>
    with WidgetsBindingObserver {
  late final LoadAuthSignUpDraftUseCase _loadDraft =
      getIt<LoadAuthSignUpDraftUseCase>();
  late final ResolvePhoneEntryRouteContextUseCase _resolveRouteContext =
      getIt<ResolvePhoneEntryRouteContextUseCase>();
  late final PhoneEntryCubit _phoneEntryCubit = getIt<PhoneEntryCubit>();
  final TextEditingController _phoneController = TextEditingController();
  final _phoneFormatter = _PakistanPhoneFormatter();
  final PhoneVerificationDialogController _verificationDialog =
      PhoneVerificationDialogController();

  bool _agreed = false;
  String _flowKind = 'phone-signup';
  bool _routeArgsRead = false;
  bool _restoredPendingPhoneAuth = false;

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;
  static const _kVerificationSuccessDelay = Duration(milliseconds: 1200);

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
    _flowKind = routeContext.flowKind;
    _restoredPendingPhoneAuth = routeContext.restoredPendingPhoneAuth;
    if (_restoredPendingPhoneAuth && routeContext.phoneNumber.isNotEmpty) {
      _prefillPhoneNumber(routeContext.phoneNumber);
    }
    _phoneEntryCubit.initialize(
      flowKind: _flowKind,
      restoredPendingPhoneAuth: _restoredPendingPhoneAuth,
      initialPhoneNumber: _phoneController.text,
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _phoneController.dispose();
    _verificationDialog.disposeController();
    unawaited(_phoneEntryCubit.close());
    super.dispose();
  }

  void _prefillPhoneNumber(String phoneNumber) {
    final digits = phoneNumber.replaceAll(RegExp(r'\D'), '');
    final localDigits = digits.startsWith('92') && digits.length >= 12
        ? digits.substring(2)
        : digits;
    _phoneController.text = localDigits.length > 10
        ? localDigits.substring(localDigits.length - 10)
        : localDigits;
    _agreed = true;
    _phoneEntryCubit.updatePhoneInput(_phoneController.text);
    _phoneEntryCubit.setAgreed(true);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        mounted &&
        _verificationDialog.needsRestore) {
      unawaited(_verificationDialog.ensureVisible(context));
    }
  }

  Future<void> _sendOtp() async {
    FocusScope.of(context).unfocus();
    // Firebase test phone numbers are supported by Phone Auth, not the
    // WhatsApp hybrid provider. Keep Fabricator WhatsApp-first, but make the
    // Architect authentication path use the real Firebase phone channel.
    final role = _loadDraft().role;
    await _phoneEntryCubit.sendOtpForChannel(
      role == AuthUserRole.architect ? 'phone' : 'whatsapp',
    );
  }

  Future<void> _sendPhoneOtp() async {
    FocusScope.of(context).unfocus();
    await _phoneEntryCubit.sendOtpForChannel('phone');
  }

  Future<void> _showVerificationSuccess({required String message}) async {
    if (!mounted) return;
    await _verificationDialog.showSuccess(context, message: message);
    await Future<void>.delayed(_kVerificationSuccessDelay);
  }

  Future<void> _showVerificationFailure({required String message}) async {
    if (!mounted) return;
    final isRateLimited = _isFirebaseRateLimitMessage(message);
    await _verificationDialog.showFailure(
      context,
      title: 'Verification failed',
      message: message,
      // Firebase temporarily blocks a number/device after repeated OTP
      // requests. Retrying from this dialog immediately repeats the blocked
      // request and extends the lockout, so wait for the cooldown instead.
      onRetry: isRateLimited
          ? null
          : () async {
              if (!mounted) return;
              await _sendOtp();
            },
    );
  }

  bool _isFirebaseRateLimitMessage(String message) {
    final normalized = message.toLowerCase();
    return normalized.contains('too many attempts') ||
        normalized.contains('sms quota exceeded') ||
        normalized.contains('temporarily blocked');
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _phoneEntryCubit,
      child: BlocConsumer<PhoneEntryCubit, PhoneEntryState>(
        listener: (context, state) async {
          switch (state.status) {
            case PhoneEntryStatus.restoringPending:
              await _verificationDialog.showVerifying(context);
              break;
            case PhoneEntryStatus.requestingOtp:
              break;
            case PhoneEntryStatus.codeSent:
            case PhoneEntryStatus.restoredPending:
            case PhoneEntryStatus.verified:
              final message = state.message;
              final navigation = state.navigation;
              if (message != null && navigation != null) {
                await _showVerificationSuccess(message: message);
                if (!context.mounted) return;
                context.read<PhoneEntryCubit>().clearTransientState();
                context.goNamed(
                  navigation.routeName,
                  extra: navigation.arguments,
                );
              }
              break;
            case PhoneEntryStatus.failure:
              final message = state.message;
              if (message != null) {
                await _showVerificationFailure(message: message);
                if (!context.mounted) return;
                context.read<PhoneEntryCubit>().clearTransientState();
              }
              break;
            case PhoneEntryStatus.idle:
              break;
          }
        },
        builder: (context, state) {
          final draft = _loadDraft();
          final fullName = state.fullName.isNotEmpty
              ? state.fullName
              : (draft.fullName.trim().isNotEmpty
                    ? draft.fullName.trim()
                    : draft.role == AuthUserRole.architect
                    ? 'Architect'
                    : 'Fabricator');
          final isWhatsappLoading =
              state.status == PhoneEntryStatus.requestingOtp &&
              state.requestedChannel == 'whatsapp';
          final isPhoneLoading =
              state.status == PhoneEntryStatus.requestingOtp &&
              state.requestedChannel == 'phone';
          final canSend = state.canSend;

          return ResponsivePage(
            designWidth: _designWidth,
            designHeight: _designHeight,
            statusBarForegroundColor: Colors.white,
            decoration: const BoxDecoration(
              image: DecorationImage(
                image: AssetImage('assets/images/ls_page_4_bg.png'),
                fit: BoxFit.cover,
              ),
            ),
            builder: (context, data) {
              final isDark = AppColors.isDark(context);
              final cardColor = isDark
                  ? AppColors.darkSurfaceElevated.withValues(alpha: 0.96)
                  : Colors.white;
              final shadowColor = isDark
                  ? const Color(0x33000000)
                  : const Color(0x66000000);
              final titleColor = AppColors.textFor(context);
              final fieldColor = isDark
                  ? AppColors.darkText
                  : const Color(0xFF303D57);
              final secondaryColor = AppColors.mutedFor(context);
              final borderColor = AppColors.borderFor(context);
              final fieldSurface = isDark
                  ? AppColors.darkSurface.withValues(alpha: 0.92)
                  : const Color(0xFFF7FAF8);
              final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;
              final defaultCardTop = data.sy(327);
              final adjustedCardTop = (defaultCardTop - (keyboardInset * 0.7))
                  .clamp(data.sy(120), defaultCardTop);

              return Stack(
                children: [
                  Positioned(
                    top: 0,
                    left: 0,
                    child: SizedBox(
                      width: data.width,
                      height: data.sy(44),
                      child: const ColoredBox(color: Colors.transparent),
                    ),
                  ),
                  Positioned(
                    top: data.sy(64),
                    left: data.sx(-10),
                    child: SizedBox(
                      width: data.sx(394),
                      height: data.sy(263),
                      child: Image.asset(
                        'assets/images/young_logo_bg.png',
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  AnimatedPositioned(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    top: adjustedCardTop,
                    left: data.sx(16),
                    child: Container(
                      width: data.sx(343),
                      padding: EdgeInsets.fromLTRB(
                        data.sx(16),
                        data.sy(16),
                        data.sx(16),
                        data.sy(10),
                      ),
                      decoration: BoxDecoration(
                        color: cardColor,
                        borderRadius: BorderRadius.circular(data.sr(12)),
                        boxShadow: [
                          BoxShadow(
                            color: shadowColor,
                            blurRadius: 35,
                            offset: const Offset(0, -10),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Hey $fullName',
                            style: TextStyle(
                              color: secondaryColor,
                              fontWeight: FontWeight.w400,
                              fontSize: data.sp(13).clamp(10.0, 13.0),
                            ),
                          ),
                          SizedBox(height: data.sy(4)),
                          Text(
                            'Verify your phone',
                            style: TextStyle(
                              color: titleColor,
                              fontWeight: FontWeight.w600,
                              fontSize: data.sp(22).clamp(16.0, 22.0),
                              height: 1.12,
                            ),
                          ),
                          SizedBox(height: data.sy(14)),
                          Text(
                            'Phone number',
                            style: TextStyle(
                              color: titleColor,
                              fontWeight: FontWeight.w600,
                              fontSize: data.sp(16).clamp(12.0, 16.0),
                            ),
                          ),
                          SizedBox(height: data.sy(8)),
                          Container(
                            height: data.sy(46).clamp(42.0, 48.0),
                            decoration: BoxDecoration(
                              color: fieldSurface,
                              border: Border.all(color: borderColor),
                              borderRadius: BorderRadius.circular(data.sr(12)),
                            ),
                            child: Row(
                              children: [
                                Padding(
                                  padding: EdgeInsets.only(left: data.sx(12)),
                                  child: Text(
                                    '+92',
                                    style: TextStyle(
                                      color: fieldColor,
                                      fontWeight: FontWeight.w500,
                                      fontSize: data.sp(15).clamp(11.0, 15.0),
                                    ),
                                  ),
                                ),
                                Icon(
                                  Icons.keyboard_arrow_down,
                                  color: secondaryColor,
                                  size: data.sr(18).clamp(14.0, 18.0),
                                ),
                                Container(
                                  width: 1,
                                  height: data.sy(20),
                                  color: borderColor,
                                  margin: EdgeInsets.symmetric(
                                    horizontal: data.sx(8),
                                  ),
                                ),
                                Expanded(
                                  child: TextField(
                                    controller: _phoneController,
                                    keyboardType: TextInputType.phone,
                                    textAlignVertical: TextAlignVertical.center,
                                    inputFormatters: <TextInputFormatter>[
                                      FilteringTextInputFormatter.digitsOnly,
                                      _phoneFormatter,
                                    ],
                                    onChanged: (value) {
                                      _phoneEntryCubit.updatePhoneInput(value);
                                      setState(() {});
                                    },
                                    cursorColor: AppColors.primaryGrStart,
                                    style: TextStyle(
                                      color: fieldColor,
                                      fontWeight: FontWeight.w500,
                                      fontSize: data.sp(15).clamp(11.0, 15.0),
                                      height: 1.0,
                                    ),
                                    decoration: InputDecoration(
                                      isDense: true,
                                      isCollapsed: true,
                                      hintText: '300-0000-000',
                                      hintStyle: TextStyle(
                                        color: secondaryColor,
                                        fontWeight: FontWeight.w400,
                                        fontSize: data.sp(15).clamp(11.0, 15.0),
                                        height: 1.0,
                                      ),
                                      border: InputBorder.none,
                                      enabledBorder: InputBorder.none,
                                      focusedBorder: InputBorder.none,
                                      contentPadding: EdgeInsets.symmetric(
                                        horizontal: data.sx(12),
                                        vertical: 0,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(height: data.sy(12)),
                          Row(
                            children: [
                              SizedBox(
                                width: data.sy(16).clamp(14.0, 16.0),
                                height: data.sy(16).clamp(14.0, 16.0),
                                child: Checkbox(
                                  value: _agreed,
                                  onChanged: (value) {
                                    final nextValue = value ?? false;
                                    _phoneEntryCubit.setAgreed(nextValue);
                                    setState(() => _agreed = nextValue);
                                  },
                                  activeColor: const Color(0xFF4C8F70),
                                  side: BorderSide(color: borderColor),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  materialTapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                              ),
                              SizedBox(width: data.sx(8)),
                              Text(
                                'Agree with Privacy Policy',
                                style: TextStyle(
                                  color: secondaryColor,
                                  fontWeight: FontWeight.w400,
                                  fontSize: data.sp(12).clamp(10.0, 12.0),
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: data.sy(12)),
                          if (OtpChannelEntryOptions.showWhatsappButton &&
                              OtpChannelEntryOptions.showPhoneButton)
                            Row(
                              children: [
                                Expanded(
                                  child: _OtpEntryButton(
                                    height: data.sy(40).clamp(36.0, 40.0),
                                    borderRadius: data.sr(6),
                                    label: 'Send OTP',
                                    enabled:
                                        canSend &&
                                        OtpChannelEntryOptions
                                            .enableWhatsappOtp,
                                    loading: isWhatsappLoading,
                                    onTap: _sendOtp,
                                    icon: _buildWhatsappIcon(),
                                  ),
                                ),
                                SizedBox(width: data.sx(8).clamp(6.0, 10.0)),
                                Expanded(
                                  child: _OtpEntryButton(
                                    height: data.sy(40).clamp(36.0, 40.0),
                                    borderRadius: data.sr(6),
                                    label: 'Send Phone OTP',
                                    enabled:
                                        canSend &&
                                        OtpChannelEntryOptions.enablePhoneOtp,
                                    loading: isPhoneLoading,
                                    onTap: _sendPhoneOtp,
                                  ),
                                ),
                              ],
                            )
                          else ...[
                            if (OtpChannelEntryOptions.showWhatsappButton)
                              _OtpEntryButton(
                                height: data.sy(40).clamp(36.0, 40.0),
                                borderRadius: data.sr(6),
                                label: 'Send OTP',
                                enabled:
                                    canSend &&
                                    OtpChannelEntryOptions.enableWhatsappOtp,
                                loading: isWhatsappLoading,
                                onTap: _sendOtp,
                                icon: _buildWhatsappIcon(),
                              ),
                            if (OtpChannelEntryOptions.showPhoneButton)
                              _OtpEntryButton(
                                height: data.sy(40).clamp(36.0, 40.0),
                                borderRadius: data.sr(6),
                                label: 'Send Phone OTP',
                                enabled:
                                    canSend &&
                                    OtpChannelEntryOptions.enablePhoneOtp,
                                loading: isPhoneLoading,
                                onTap: _sendPhoneOtp,
                              ),
                          ],
                          SizedBox(height: data.sy(6).clamp(4.0, 8.0)),
                          Center(
                            child: Text.rich(
                              TextSpan(
                                style: TextStyle(
                                  color: secondaryColor,
                                  fontWeight: FontWeight.w400,
                                  fontSize: data.sp(11).clamp(9.0, 11.0),
                                ),
                                children: [
                                  const TextSpan(
                                    text: 'Already have an account? ',
                                  ),
                                  WidgetSpan(
                                    alignment: PlaceholderAlignment.baseline,
                                    baseline: TextBaseline.alphabetic,
                                    child: GestureDetector(
                                      onTap: () {
                                        context.goNamed(
                                          AppRouter.loginSignupSixSignIn,
                                        );
                                      },
                                      child: Text(
                                        'Log in',
                                        style: TextStyle(
                                          color: const Color(0xFF2F7C5C),
                                          fontWeight: FontWeight.w500,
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

  Widget _buildWhatsappIcon({double size = 20, Color color = Colors.white}) {
    return SvgPicture.asset(
      'assets/images/whatsapp_otp.svg',
      width: size,
      height: size,
      colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
    );
  }
}

class _OtpEntryButton extends StatelessWidget {
  const _OtpEntryButton({
    required this.height,
    required this.borderRadius,
    required this.label,
    required this.enabled,
    required this.loading,
    required this.onTap,
    this.icon,
  });

  final double height;
  final double borderRadius;
  final String label;
  final bool enabled;
  final bool loading;
  final Future<void> Function() onTap;
  final Widget? icon;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: height,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: enabled
                ? const [Color(0xFF4C8F70), Color(0xFF3A7057)]
                : const [Color(0xFFB6C2BD), Color(0xFFA9B7B1)],
          ),
          borderRadius: BorderRadius.circular(borderRadius),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(borderRadius),
            onTap: enabled ? () => unawaited(onTap()) : null,
            child: Center(
              child: loading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (icon != null) ...[
                              icon!,
                              const SizedBox(width: 8),
                            ],
                            Text(
                              label,
                              maxLines: 1,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                                fontSize: 16,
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

class _PakistanPhoneFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    final limited = digits.length > 10 ? digits.substring(0, 10) : digits;
    final formatted = _format(limited);

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
      composing: TextRange.empty,
    );
  }

  String _format(String digits) {
    if (digits.isEmpty) return '';
    if (digits.length <= 3) return digits;
    if (digits.length <= 7) {
      return '${digits.substring(0, 3)}-${digits.substring(3)}';
    }
    return '${digits.substring(0, 3)}-${digits.substring(3, 7)}-${digits.substring(7)}';
  }
}
