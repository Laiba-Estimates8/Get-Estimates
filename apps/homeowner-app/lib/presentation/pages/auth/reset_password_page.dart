import 'package:app/app/router/app_router.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class ResetPasswordPage extends StatefulWidget {
  const ResetPasswordPage({super.key});

  @override
  State<ResetPasswordPage> createState() => _ResetPasswordPageState();
}

class _ResetPasswordPageState extends State<ResetPasswordPage> {
  static const _designWidth = 375.0;
  static const _designHeight = 812.0;
  final TextEditingController _phoneController = TextEditingController();
  final _phoneFormatter = _PakistanPhoneFormatter();

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ResponsivePage(
      designWidth: _designWidth,
      designHeight: _designHeight,
      statusBarForegroundColor: Colors.white,
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkBackground : null,
        gradient: isDark
            ? null
            : const LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [Color(0xFF4C8F70), Color(0xFF3A7057)],
              ),
      ),
      builder: (context, data) {
        final headerWidth = (data.width * 0.8).clamp(280.0, 460.0);
        final headerLeft = (data.width - headerWidth) / 2;
        final cardWidth = homeOwnerConstrainedContentWidth(
          data,
          phoneWidthFactor: 0.84,
          tabletWidthFactor: 0.54,
          minWidth: 300.0,
          maxWidth: 500.0,
        );
        final cardLeft = (data.width - cardWidth) / 2;
        final topBlockTop = data.sy(152).clamp(110.0, 165.0);
        final topBlockHeight = data.sy(190).clamp(150.0, 205.0);
        final desiredCardHeight = data.sy(207).clamp(180.0, 220.0);
        final cardTopMin = topBlockTop + topBlockHeight + data.sy(16);
        final cardHeight = data.fitHeight(
          preferredHeight: desiredCardHeight,
          top: cardTopMin,
          minHeight: 165.0,
        );
        final keyboardLift = 0.0;
        final cardTop = data.fitTop(
          preferredTop: data.sy(370) - keyboardLift,
          childHeight: cardHeight,
          minTop: cardTopMin,
        );

        return Stack(
          children: [
            Positioned(
              top: data.sy(-28),
              left: data.sx(-190),
              child: SizedBox(
                width: data.sx(649),
                height: data.sy(840),
                child: IgnorePointer(
                  child: Image.asset(
                    'assets/images/onboarding_page_2_bg_effect.png',
                    fit: BoxFit.fill,
                  ),
                ),
              ),
            ),
            Positioned(
              top: data.sy(-8),
              left: 0,
              child: IgnorePointer(
                child: Container(
                  width: data.width,
                  height: data.sy(445),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: const [0.08, 1.0],
                      colors: [
                        Colors.black.withValues(alpha: 0.5),
                        Colors.black.withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (isDark)
              const Positioned.fill(
                child: IgnorePointer(
                  child: ColoredBox(color: Color(0x42000000)),
                ),
              ),
            Positioned(
              top: topBlockTop,
              left: headerLeft,
              child: SizedBox(
                width: headerWidth,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.key_rounded,
                      color: Colors.white,
                      size: data.sy(66).clamp(52.0, 66.0),
                    ),
                    SizedBox(height: data.sy(4)),
                    Text(
                      'Reset your password',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: data.sy(22).clamp(18.0, 22.0),
                        height: 32 / 22,
                      ),
                    ),
                    SizedBox(height: data.sy(4)),
                    Text(
                      'Please enter your number. We will\nsend a code to your phone to reset\nyour password.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: const Color(0xFFE6E6E6),
                        fontWeight: FontWeight.w400,
                        fontSize: data.sy(14).clamp(11.0, 14.0),
                        height: 24 / 14,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              top: MediaQuery.viewPaddingOf(context).top +
                  data.sy(54).clamp(44.0, 60.0),
              left: data.sx(20),
              child: IconButton(
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                onPressed: () => _goBack(context),
                icon: Icon(
                  Icons.arrow_back_ios_new_rounded,
                  color: Colors.white,
                  size: data.sr(22).clamp(18.0, 24.0),
                ),
              ),
            ),
            Positioned(
              top: cardTop,
              left: cardLeft,
              child: Container(
                width: cardWidth,
                height: cardHeight,
                padding: EdgeInsets.fromLTRB(
                  data.sx(20),
                  data.sy(22),
                  data.sx(20),
                  data.sy(20),
                ),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkSurface : Colors.white,
                  border: Border.all(
                    color: isDark
                        ? AppColors.darkBorder
                        : const Color(0xFFD7D7D7),
                  ),
                  borderRadius: BorderRadius.circular(data.sy(25)),
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return Column(
                      children: [
                        _ResetPhoneField(
                          data: data,
                          controller: _phoneController,
                          formatter: _phoneFormatter,
                        ),
                        const Spacer(),
                        SizedBox(
                          width: constraints.maxWidth,
                          height: data.sy(50).clamp(44.0, 50.0),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                begin: Alignment.centerLeft,
                                end: Alignment.centerRight,
                                colors: [Color(0xFF4C8F70), Color(0xFF3A7057)],
                              ),
                              borderRadius: BorderRadius.circular(data.sy(14)),
                            ),
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(
                                  data.sy(14),
                                ),
                                onTap: () {
                                  Navigator.of(context).pushNamed(
                                    AppRouter.loginSignupFiveOtpVerification,
                                    arguments: const {'flow': 'reset-password'},
                                  );
                                },
                                child: Center(
                                  child: Text(
                                    'Send my code',
                                    style: TextStyle(
                                      color: const Color(0xFFF0F5F3),
                                      fontWeight: FontWeight.w600,
                                      fontSize: data.sy(14).clamp(12.0, 14.0),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  void _goBack(BuildContext context) {
    final nav = Navigator.of(context);
    if (nav.canPop()) {
      nav.pop();
      return;
    }
    nav.pushReplacementNamed(AppRouter.loginSignupSixSignIn);
  }
}

class _ResetPhoneField extends StatelessWidget {
  const _ResetPhoneField({
    required this.data,
    required this.controller,
    required this.formatter,
  });

  final ResponsivePageData data;
  final TextEditingController controller;
  final TextInputFormatter formatter;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SizedBox(
      width: double.infinity,
      height: data.sy(63).clamp(56.0, 63.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Phone number',
            style: TextStyle(
              color: isDark ? AppColors.darkText : const Color(0xFF1F1F39),
              fontWeight: FontWeight.w600,
              fontSize: data.sy(12).clamp(10.0, 12.0),
              height: 16 / 12,
            ),
          ),
          SizedBox(height: data.sy(8)),
          Row(
            children: [
              Icon(
                Icons.phone_iphone_outlined,
                size: data.sy(16).clamp(12.0, 16.0),
                color: isDark
                    ? AppColors.darkMutedText
                    : const Color(0xFFA2A8B7),
              ),
              SizedBox(width: data.sx(10)),
              Text(
                '+92',
                style: TextStyle(
                  color: isDark ? AppColors.darkText : const Color(0xFF646464),
                  fontWeight: FontWeight.w500,
                  fontSize: data.sy(14).clamp(12.0, 14.0),
                  height: 24 / 14,
                ),
              ),
              SizedBox(width: data.sx(8)),
              Icon(
                Icons.keyboard_arrow_down,
                color: isDark
                    ? AppColors.darkMutedText
                    : const Color(0xFF8C93A1),
                size: data.sy(16).clamp(12.0, 16.0),
              ),
              SizedBox(width: data.sx(8)),
              Container(
                width: 1,
                height: data.sy(18),
                color: isDark
                    ? AppColors.darkBorder
                    : const Color(0xFFD7D7D7),
              ),
              SizedBox(width: data.sx(10)),
              Expanded(
                child: TextField(
                  controller: controller,
                  keyboardType: TextInputType.phone,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    formatter,
                  ],
                  style: TextStyle(
                    color: isDark
                        ? AppColors.darkText
                        : const Color(0xFF646464),
                    fontWeight: FontWeight.w400,
                    fontSize: data.sy(14).clamp(12.0, 14.0),
                    height: 24 / 14,
                  ),
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: '300-0000-000',
                    hintStyle: TextStyle(
                      color: isDark
                          ? AppColors.darkMutedText
                          : const Color(0xFF646464),
                      fontWeight: FontWeight.w400,
                      fontSize: data.sy(14).clamp(12.0, 14.0),
                      height: 24 / 14,
                    ),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ),
            ],
          ),
          const Spacer(),
          Divider(
            height: 1,
            thickness: 1,
            color: isDark ? AppColors.darkBorder : const Color(0xFFD7D7D7),
          ),
        ],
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
