import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:app/core/auth/sign_up_flow.dart';
import 'package:app/app/router/app_router.dart';

class LoginSignupPageFourPhoneNumber extends StatefulWidget {
  const LoginSignupPageFourPhoneNumber({super.key});

  @override
  State<LoginSignupPageFourPhoneNumber> createState() =>
      _LoginSignupPageFourPhoneNumberState();
}

class _LoginSignupPageFourPhoneNumberState
    extends State<LoginSignupPageFourPhoneNumber> {
  final TextEditingController _phoneController = TextEditingController();
  final _phoneFormatter = _PakistanPhoneFormatter();
  bool _agreed = false;

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fullName = (SignUpFlow.instance.fullName?.trim().isNotEmpty ?? false)
        ? SignUpFlow.instance.fullName!.trim()
        : 'User';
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
        final adjustedCardTop = (defaultCardTop - (keyboardInset * 0.7)).clamp(
          data.sy(120),
          defaultCardTop,
        );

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
                      offset: Offset(0, -10),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hey $fullName 👋',
                      style: TextStyle(
                        color: secondaryColor,
                        fontWeight: FontWeight.w400,
                        fontSize: data.sp(13).clamp(10.0, 13.0),
                      ),
                    ),
                    SizedBox(height: data.sy(4)),
                    Text(
                      'Verification to access',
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
                                filled: false,
                                hintText: '000-0000-000',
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
                              setState(() {
                                _agreed = value ?? false;
                              });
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
                    SizedBox(
                      width: double.infinity,
                      height: data.sy(40).clamp(36.0, 40.0),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                            colors: [Color(0xFF4C8F70), Color(0xFF3A7057)],
                          ),
                          borderRadius: BorderRadius.circular(data.sr(6)),
                        ),
                        child: Material(
                          color: Colors.transparent,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(data.sr(6)),
                              onTap: () {
                                FocusScope.of(context).unfocus();
                                SignUpFlow.instance.setPhoneNumber(
                                  '+92 ${_phoneController.text.trim()}',
                                );
                                Navigator.of(context).pushReplacementNamed(
                                  AppRouter.loginSignupFiveOtpVerification,
                                );
                              },
                            child: Center(
                              child: Text(
                                'Get OTP',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                  fontSize: data.sp(16).clamp(12.0, 16.0),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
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
                            const TextSpan(text: 'You Already have Account ? '),
                            WidgetSpan(
                              alignment: PlaceholderAlignment.baseline,
                              baseline: TextBaseline.alphabetic,
                              child: GestureDetector(
                                onTap: () {
                                  Navigator.of(context).pushReplacementNamed(
                                    AppRouter.loginSignupSixSignIn,
                                  );
                                },
                                child: Text(
                                  'Log in',
                                  style: TextStyle(
                                    color: const Color(0xFF2F7C5C),
                                    fontWeight: FontWeight.w500,
                                    fontSize: data.sp(11).clamp(9.0, 11.0),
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
