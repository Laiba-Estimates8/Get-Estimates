import 'dart:async';

import 'package:app/app/router/app_router.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class LoginSignupPageFiveOtpVerification extends StatefulWidget {
  const LoginSignupPageFiveOtpVerification({super.key});

  @override
  State<LoginSignupPageFiveOtpVerification> createState() =>
      _LoginSignupPageFiveOtpVerificationState();
}

class _LoginSignupPageFiveOtpVerificationState
    extends State<LoginSignupPageFiveOtpVerification> {
  static const _designWidth = 375.0;
  static const _designHeight = 812.0;
  static const _otpLength = 6;
  static const _initialResendSeconds = 30;

  late final List<TextEditingController> _otpControllers = List.generate(
    _otpLength,
    (_) => TextEditingController(),
  );
  late final List<FocusNode> _otpFocusNodes = List.generate(
    _otpLength,
    (_) => FocusNode(),
  );
  int _secondsRemaining = _initialResendSeconds;
  Timer? _resendTimer;

  @override
  void initState() {
    super.initState();
    _startResendTimer();
  }

  @override
  void dispose() {
    _resendTimer?.cancel();
    for (final controller in _otpControllers) {
      controller.dispose();
    }
    for (final node in _otpFocusNodes) {
      node.dispose();
    }
    super.dispose();
  }

  void _startResendTimer() {
    _resendTimer?.cancel();
    _secondsRemaining = _initialResendSeconds;
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_secondsRemaining == 0) {
        timer.cancel();
        return;
      }
      setState(() {
        _secondsRemaining -= 1;
      });
    });
  }

  void _onResendTap() {
    for (final controller in _otpControllers) {
      controller.clear();
    }
    _otpFocusNodes.first.requestFocus();
    _startResendTimer();
  }

  void _onOtpChanged(int index, String value) {
    if (value.isNotEmpty && index < _otpLength - 1) {
      _otpFocusNodes[index + 1].requestFocus();
    }
    if (value.isEmpty && index > 0) {
      _otpFocusNodes[index - 1].requestFocus();
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final routeArgs = ModalRoute.of(context)?.settings.arguments;
    final isResetFlow =
        routeArgs is Map && routeArgs['flow'] == 'reset-password';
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
        final titleColor = Colors.white;
        final subtitleColor = isDark
            ? AppColors.darkText.withValues(alpha: 0.9)
            : const Color(0xFFF4F6F5);
        final otpFill = isDark
            ? AppColors.darkSurfaceElevated.withValues(alpha: 0.9)
            : Colors.white.withValues(alpha: 0.16);
        final otpBorderFilled = isDark
            ? AppColors.primaryGrStart
            : const Color(0xFFCFD6D2);
        final otpBorderIdle = isDark
            ? AppColors.darkBorder
            : const Color(0xFFE5E8EC);
        final otpTextColor = isDark ? AppColors.darkText : const Color(0xFF3D444F);
        final buttonFill = isDark ? AppColors.darkSurfaceElevated : Colors.white;
        final buttonText = isDark ? AppColors.darkText : const Color(0xFF1F242C);
        final canConfirm = _otpControllers.every(
          (controller) => controller.text.isNotEmpty,
        );
        final bottomSafeInset = data.bottomOffset;
        final otpBoxSize = data.sr(52).clamp(42.0, 58.0);
        final buttonHeight = data.sy(44).clamp(38.0, 44.0);
        final buttonBottomGap = 10.0;
        final contentTopInset = data.sy(34).clamp(24.0, 44.0);
        final reservedBottomSpace =
            buttonHeight + buttonBottomGap + bottomSafeInset + data.sy(28);

        return GestureDetector(
          onTap: () => FocusScope.of(context).unfocus(),
          child: SizedBox.expand(
            child: Stack(
              children: [
                SingleChildScrollView(
                  physics: const ClampingScrollPhysics(),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: data.height - data.topOffset - bottomSafeInset,
                    ),
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        data.sx(16),
                        data.sy(12) + contentTopInset,
                        data.sx(16),
                        reservedBottomSpace,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: data.sr(24).clamp(20.0, 24.0),
                            height: data.sr(24).clamp(20.0, 24.0),
                            child: DecoratedBox(
                              decoration: const BoxDecoration(
                                color: Color(0x33FFFFFF),
                                shape: BoxShape.circle,
                              ),
                              child: IconButton(
                                padding: EdgeInsets.zero,
                                splashRadius: data.sr(16).clamp(12.0, 16.0),
                                icon: Icon(
                                  Icons.close,
                                  color: Colors.white,
                                  size: data.sr(14).clamp(12.0, 14.0),
                                ),
                                onPressed: () {
                                  final navigator = Navigator.of(context);
                                  if (navigator.canPop()) {
                                    navigator.pop();
                                  } else {
                                    navigator.pushReplacementNamed(
                                      AppRouter.loginSignupFourPhoneNumber,
                                    );
                                  }
                                },
                              ),
                            ),
                          ),
                          SizedBox(height: data.sy(20)),
                          Text(
                            'Verify Your PIN',
                            style: TextStyle(
                              color: titleColor,
                              fontWeight: FontWeight.w600,
                              fontSize: data.sp(28).clamp(20.0, 28.0),
                            ),
                          ),
                          SizedBox(height: data.sy(6)),
                          Text(
                            'Please enter the verification code sent to\nyour phone number',
                            style: TextStyle(
                              color: subtitleColor,
                              fontWeight: FontWeight.w400,
                              fontSize: data.sp(12).clamp(10.0, 12.0),
                              height: 1.3,
                            ),
                          ),
                          SizedBox(height: data.sy(18)),
                          Center(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: List.generate(_otpLength, (index) {
                                return Padding(
                                  padding: EdgeInsets.only(
                                    right: index == _otpLength - 1
                                        ? 0
                                        : data.sx(8).clamp(6.0, 10.0),
                                  ),
                                  child: SizedBox(
                                    width: otpBoxSize,
                                    height: otpBoxSize,
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: otpFill,
                                        borderRadius: BorderRadius.circular(
                                          data.sr(14),
                                        ),
                                        border: Border.all(
                                          color:
                                              _otpControllers[index]
                                                  .text
                                                  .isNotEmpty
                                              ? otpBorderFilled
                                              : otpBorderIdle,
                                          width: _otpControllers[index]
                                                  .text
                                                  .isNotEmpty
                                              ? 1.3
                                              : 1,
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black.withValues(
                                              alpha: isDark ? 0.18 : 0.08,
                                            ),
                                            blurRadius: 12,
                                            offset: const Offset(0, 6),
                                          ),
                                        ],
                                      ),
                                      alignment: Alignment.center,
                                      child: TextField(
                                        controller: _otpControllers[index],
                                        focusNode: _otpFocusNodes[index],
                                        keyboardType: TextInputType.number,
                                        textAlign: TextAlign.center,
                                        textInputAction: index == _otpLength - 1
                                            ? TextInputAction.done
                                            : TextInputAction.next,
                                        inputFormatters: [
                                          FilteringTextInputFormatter
                                              .digitsOnly,
                                          LengthLimitingTextInputFormatter(1),
                                        ],
                                        onChanged: (value) =>
                                            _onOtpChanged(index, value),
                                        cursorColor: AppColors.primaryGrStart,
                                        style: TextStyle(
                                          color: otpTextColor,
                                          fontWeight: FontWeight.w600,
                                          fontSize: data
                                              .sp(20)
                                              .clamp(16.0, 20.0),
                                        ),
                                        decoration: const InputDecoration(
                                          isCollapsed: true,
                                          filled: false,
                                          border: InputBorder.none,
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }),
                            ),
                          ),
                          SizedBox(height: data.sy(14).clamp(10.0, 16.0)),
                          Align(
                            alignment: Alignment.centerRight,
                            child: _secondsRemaining > 0
                                ? Text(
                                    'Expired after ${_secondsRemaining}s',
                                    style: TextStyle(
                                      color: subtitleColor,
                                      fontWeight: FontWeight.w400,
                                      fontSize: data.sp(9).clamp(8.0, 9.0),
                                    ),
                                  )
                                : TextButton(
                                    onPressed: _onResendTap,
                                    style: TextButton.styleFrom(
                                      padding: EdgeInsets.zero,
                                      minimumSize: Size.zero,
                                      tapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                    ),
                                    child: Text(
                                      'Resend',
                                      style: TextStyle(
                                        color: const Color(0xFFFFFFFF),
                                        fontWeight: FontWeight.w600,
                                        fontSize: data.sp(11).clamp(9.0, 11.0),
                                      ),
                                    ),
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: data.sx(16),
                  right: data.sx(16),
                  bottom: 0,
                  child: Padding(
                    padding: EdgeInsets.only(bottom: buttonBottomGap),
                    child: SizedBox(
                      width: double.infinity,
                      height: buttonHeight,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: canConfirm
                              ? buttonFill
                              : buttonFill.withValues(alpha: 0.7),
                          borderRadius: BorderRadius.circular(data.sr(8)),
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(data.sr(8)),
                            onTap: canConfirm
                                ? () {
                                    if (isResetFlow) {
                                      Navigator.of(
                                        context,
                                      ).pushReplacementNamed(
                                        AppRouter.changePassword,
                                      );
                                    } else {
                                      Navigator.of(
                                        context,
                                      ).pushReplacementNamed(
                                        AppRouter.loginSignupSixSignIn,
                                      );
                                    }
                                  }
                                : null,
                            child: Center(
                              child: Text(
                                'Confirm',
                                style: TextStyle(
                                  color: buttonText,
                                  fontWeight: FontWeight.w600,
                                  fontSize: data.sp(14).clamp(12.0, 14.0),
                                ),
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
  }
}
