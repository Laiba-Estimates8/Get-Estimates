import 'dart:math' as math;

import 'package:app/core/di/injection.dart';
import 'package:app/core/utils/app_router.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/core/shared/presentation/widgets/responsive_page.dart';
import 'package:app/features/auth/domain/usecases/load_auth_sign_up_draft_usecase.dart';
import 'package:app/features/auth/domain/usecases/save_auth_sign_up_draft_usecase.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

class LoginSignupPageThreeSignUpForm extends StatefulWidget {
  const LoginSignupPageThreeSignUpForm({super.key});

  @override
  State<LoginSignupPageThreeSignUpForm> createState() =>
      _LoginSignupPageThreeSignUpFormState();
}

class _LoginSignupPageThreeSignUpFormState
    extends State<LoginSignupPageThreeSignUpForm> {
  late final LoadAuthSignUpDraftUseCase _loadDraft =
      getIt<LoadAuthSignUpDraftUseCase>();
  late final SaveAuthSignUpDraftUseCase _saveDraft =
      getIt<SaveAuthSignUpDraftUseCase>();
  bool _hasAcceptedTerms = true;
  String? _selectedCity;
  final TextEditingController _fullNameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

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

  static const _designWidth = 375.0;
  static const _designHeight = 962.0;

  bool get _passwordsMatch =>
      _passwordController.text == _confirmPasswordController.text;

  @override
  void initState() {
    super.initState();
    final draft = _loadDraft();
    _fullNameController.text = draft.fullName;
    _selectedCity = draft.city.isEmpty ? null : draft.city;
    _passwordController.text = draft.password;
    _confirmPasswordController.text = draft.password;
  }

  void _onSignInTap() {
    context.goNamed(AppRouter.loginSignupSixSignIn);
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ResponsivePage(
      designWidth: _designWidth,
      designHeight: _designHeight,
      statusBarForegroundColor: Colors.white,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [Color(0xFF4C8F70), Color(0xFF3A7057)],
        ),
      ),
      builder: (context, data) {
        final isDark = AppColors.isDark(context);
        final cardColor = isDark
            ? AppColors.darkSurfaceElevated.withValues(alpha: 0.97)
            : Colors.white;
        final cardBorder = AppColors.borderFor(context);
        final titleColor = AppColors.textFor(context);
        final secondaryColor = AppColors.mutedFor(context);
        final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;
        final keyboardShift = (keyboardInset * 0.5).clamp(0.0, data.sy(180));
        final topBlockTop = (data.sy(89) - (keyboardShift * 0.4)).clamp(
          16.0,
          110.0,
        );
        final topBlockHeight = data.sy(193).clamp(150.0, 193.0);
        final desiredFormHeight = data.sy(512.0).clamp(460.0, 530.0);
        final availableFormHeight =
            data.height -
            data.topOffset -
            data.bottomOffset -
            topBlockTop -
            topBlockHeight -
            data.sy(12);
        final formHeight = availableFormHeight < desiredFormHeight
            ? availableFormHeight.clamp(280.0, desiredFormHeight)
            : desiredFormHeight;
        final formTopMin = topBlockTop + topBlockHeight + data.sy(14);
        final formTopMax =
            data.height - data.topOffset - data.bottomOffset - formHeight;
        final formTop = formTopMax >= formTopMin
            ? (data.sy(326.96) - keyboardShift).clamp(formTopMin, formTopMax)
            : math.max(formTopMax, formTopMin);
        final canProceed = _hasAcceptedTerms;

        return Stack(
          children: [
            Positioned(
              top: data.sy(-28),
              left: data.sx(-251.49),
              child: SizedBox(
                width: data.sx(767.9833374023438),
                height: data.sy(994.0003051757812),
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
                  height: data.sy(460),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: const [0.08, 0.7, 1.0],
                      colors: [
                        Colors.black.withValues(alpha: 0.42),
                        Colors.black.withValues(alpha: 0.2),
                        Colors.black.withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            AnimatedPositioned(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              top: topBlockTop,
              left: data.sx(32),
              child: SizedBox(
                width: data.sx(311),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      height: data.sy(74).clamp(58.0, 74.0),
                      width: data.sy(74).clamp(58.0, 74.0),
                      child: Image.asset(
                        'assets/images/ls_page_3_logo.png',
                        fit: BoxFit.contain,
                      ),
                    ),
                    SizedBox(height: data.sy(15).clamp(8.0, 15.0)),
                    Text(
                      'Sign up',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: data.sy(34).clamp(20.0, 28.0),
                        color: Colors.white,
                      ),
                    ),
                    SizedBox(height: data.sy(12).clamp(6.0, 12.0)),
                    Text(
                      'Please enter your details to sign up and\ncreate an account.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontWeight: FontWeight.w400,
                        fontSize: data.sy(16).clamp(11.0, 16.0),
                        height: 1.3,
                        color: Colors.white.withValues(alpha: 0.88),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            AnimatedPositioned(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              top: formTop,
              left: data.sx(10),
              child: Container(
                width: data.sx(353),
                height: formHeight,
                padding: EdgeInsets.fromLTRB(
                  data.sx(21),
                  data.sy(15),
                  data.sx(21),
                  data.sy(6).clamp(4.0, 8.0),
                ),
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(data.sy(25)),
                  border: Border.all(color: cardBorder),
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return Column(
                      children: [
                        Flexible(
                          fit: FlexFit.loose,
                          child: SingleChildScrollView(
                            physics: const ClampingScrollPhysics(),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Center(
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        'Already have an account? ',
                                        style: TextStyle(
                                          color: secondaryColor,
                                          fontWeight: FontWeight.w400,
                                          fontSize: data
                                              .sy(11)
                                              .clamp(10.0, 11.5),
                                        ),
                                      ),
                                      GestureDetector(
                                        onTap: _onSignInTap,
                                        child: Text(
                                          'Sign In',
                                          style: TextStyle(
                                            color: const Color(0xFF2F7C5C),
                                            fontWeight: FontWeight.w600,
                                            fontSize: data
                                                .sy(11)
                                                .clamp(10.0, 11.5),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                SizedBox(height: data.sy(25).clamp(20.0, 28.0)),
                                _NameInputField(
                                  data: data,
                                  controller: _fullNameController,
                                ),
                                SizedBox(height: data.sy(25).clamp(20.0, 28.0)),
                                _CityDropdownField(
                                  data: data,
                                  selectedCity: _selectedCity,
                                  cities: _pakistanCities,
                                  onChanged: (value) {
                                    setState(() {
                                      _selectedCity = value;
                                    });
                                  },
                                ),
                                SizedBox(height: data.sy(25).clamp(20.0, 28.0)),
                                _PasswordInputField(
                                  data: data,
                                  label: 'Password',
                                  hintText: '***********',
                                  controller: _passwordController,
                                  obscureText: _obscurePassword,
                                  onToggleVisibility: () {
                                    setState(() {
                                      _obscurePassword = !_obscurePassword;
                                    });
                                  },
                                  onChanged: (_) {
                                    setState(() {});
                                  },
                                ),
                                SizedBox(height: data.sy(25).clamp(20.0, 28.0)),
                                _PasswordInputField(
                                  data: data,
                                  label: 'Confirm Password',
                                  hintText: '***********',
                                  controller: _confirmPasswordController,
                                  obscureText: _obscureConfirmPassword,
                                  onToggleVisibility: () {
                                    setState(() {
                                      _obscureConfirmPassword =
                                          !_obscureConfirmPassword;
                                    });
                                  },
                                  onChanged: (_) {
                                    setState(() {});
                                  },
                                ),
                                if (_confirmPasswordController
                                        .text
                                        .isNotEmpty &&
                                    !_passwordsMatch) ...[
                                  SizedBox(height: data.sy(6).clamp(4.0, 7.0)),
                                  Text(
                                    'Passwords do not match.',
                                    style: TextStyle(
                                      color: const Color(0xFFD13E3E),
                                      fontWeight: FontWeight.w500,
                                      fontSize: data.sy(11).clamp(9.0, 11.0),
                                    ),
                                  ),
                                ],
                                SizedBox(height: data.sy(25).clamp(20.0, 28.0)),
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _TermsToggle(
                                      data: data,
                                      isChecked: _hasAcceptedTerms,
                                      onChanged: (value) {
                                        setState(() {
                                          _hasAcceptedTerms = value;
                                        });
                                      },
                                    ),
                                    SizedBox(width: data.sx(10)),
                                    Expanded(
                                      child: Text.rich(
                                        TextSpan(
                                          style: TextStyle(
                                            color: titleColor,
                                            fontWeight: FontWeight.w400,
                                            fontSize: data
                                                .sy(12)
                                                .clamp(9.0, 10.5),
                                            height: 1.25,
                                          ),
                                          children: const [
                                            TextSpan(
                                              text:
                                                  'By continuing, you agree to our ',
                                            ),
                                            TextSpan(
                                              text: 'Terms of Service',
                                              style: TextStyle(
                                                color: Color(0xFF2F7C5C),
                                              ),
                                            ),
                                            TextSpan(text: ' and '),
                                            TextSpan(
                                              text: 'Privacy Policy.',
                                              style: TextStyle(
                                                color: Color(0xFF2F7C5C),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                        SizedBox(height: data.sy(25).clamp(20.0, 28.0)),
                        SizedBox(
                          height: data.sy(50).clamp(44.0, 50.0),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.centerLeft,
                                end: Alignment.centerRight,
                                colors: canProceed
                                    ? const [
                                        Color(0xFF4C8F70),
                                        Color(0xFF3A7057),
                                      ]
                                    : const [
                                        Color(0xFFB6C2BD),
                                        Color(0xFFA9B7B1),
                                      ],
                              ),
                              borderRadius: BorderRadius.circular(data.sy(14)),
                            ),
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(
                                  data.sy(14),
                                ),
                                onTap: canProceed
                                    ? () async {
                                        await _saveDraft(
                                          _loadDraft().copyWith(
                                            fullName: _fullNameController.text
                                                .trim(),
                                            city: (_selectedCity ?? '').trim(),
                                            password: _passwordController.text,
                                          ),
                                        );
                                        if (!context.mounted) return;
                                        context.goNamed(
                                          AppRouter.loginSignupFourPhoneNumber,
                                          extra: const {'flow': 'phone-signup'},
                                        );
                                      }
                                    : null,
                                child: Center(
                                  child: Text(
                                    'Next',
                                    style: TextStyle(
                                      color: canProceed
                                          ? Colors.white
                                          : const Color(0xFFF1F4F2),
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
}

class _PasswordInputField extends StatelessWidget {
  const _PasswordInputField({
    required this.data,
    required this.label,
    required this.hintText,
    required this.controller,
    required this.obscureText,
    required this.onToggleVisibility,
    required this.onChanged,
  });

  final ResponsivePageData data;
  final String label;
  final String hintText;
  final TextEditingController controller;
  final bool obscureText;
  final VoidCallback onToggleVisibility;
  final ValueChanged<String> onChanged;
  static const String _passwordSvg =
      '''<svg xmlns="http://www.w3.org/2000/svg" width="200" height="200" viewBox="0 0 24 24"><path fill="#979797" d="m10.758 11.828l7.849-7.849l1.414 1.414l-1.414 1.414l2.474 2.475l-1.414 1.415l-2.475-2.475l-1.414 1.414l2.121 2.121l-1.414 1.414l-2.121-2.12l-2.192 2.191a5.002 5.002 0 0 1-7.708 6.293a5 5 0 0 1 6.294-7.707Zm-.637 6.293A3 3 0 1 0 5.88 13.88a3 3 0 0 0 4.242 4.242Z"/></svg>''';

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final titleColor = AppColors.textFor(context);
    final fieldColor = isDark ? AppColors.darkText : const Color(0xFF6B6B6B);
    final hintColor = AppColors.mutedFor(context);
    final iconColor = isDark
        ? AppColors.darkMutedText
        : const Color(0xFFA2A8B7);
    final dividerColor = AppColors.borderFor(context);
    final surfaceColor = isDark
        ? AppColors.darkSurface.withValues(alpha: 0.92)
        : const Color(0xFFF7FAF8);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: titleColor,
            fontWeight: FontWeight.w600,
            fontSize: data.sy(11).clamp(10.0, 11.5),
          ),
        ),
        SizedBox(height: data.sy(4)),
        Container(
          height: data.sy(46).clamp(44.0, 50.0),
          padding: EdgeInsets.symmetric(horizontal: data.sx(12)),
          decoration: BoxDecoration(
            color: surfaceColor,
            border: Border.all(color: dividerColor),
            borderRadius: BorderRadius.circular(data.sr(12)),
          ),
          child: Row(
            children: [
              SizedBox(
                width: data.sy(16).clamp(12.0, 16.0),
                height: data.sy(16).clamp(12.0, 16.0),
                child: SvgPicture.string(
                  _passwordSvg,
                  fit: BoxFit.contain,
                  colorFilter: ColorFilter.mode(iconColor, BlendMode.srcIn),
                ),
              ),
              SizedBox(width: data.sx(10)),
              Expanded(
                child: TextField(
                  controller: controller,
                  obscureText: obscureText,
                  obscuringCharacter: '*',
                  onChanged: onChanged,
                  cursorColor: AppColors.primaryGrStart,
                  style: TextStyle(
                    color: fieldColor,
                    fontWeight: FontWeight.w500,
                    fontSize: data.sy(12).clamp(11.0, 12.5),
                  ),
                  decoration: InputDecoration(
                    isDense: true,
                    filled: false,
                    hintText: hintText,
                    hintStyle: TextStyle(
                      color: hintColor,
                      fontWeight: FontWeight.w400,
                      fontSize: data.sy(12).clamp(11.0, 12.5),
                    ),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ),
              GestureDetector(
                onTap: onToggleVisibility,
                child: Icon(
                  obscureText
                      ? Icons.remove_red_eye_outlined
                      : Icons.visibility_off_outlined,
                  color: iconColor,
                  size: data.sy(16).clamp(12.0, 16.0),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _NameInputField extends StatelessWidget {
  const _NameInputField({required this.data, required this.controller});

  final ResponsivePageData data;
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final titleColor = AppColors.textFor(context);
    final fieldColor = isDark ? AppColors.darkText : const Color(0xFF6B6B6B);
    final hintColor = AppColors.mutedFor(context);
    final iconColor = isDark
        ? AppColors.darkMutedText
        : const Color(0xFFA2A8B7);
    final dividerColor = AppColors.borderFor(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Your name',
          style: TextStyle(
            color: titleColor,
            fontWeight: FontWeight.w600,
            fontSize: data.sy(11).clamp(10.0, 11.5),
          ),
        ),
        SizedBox(height: data.sy(4)),
        Container(
          height: data.sy(46).clamp(44.0, 50.0),
          padding: EdgeInsets.symmetric(horizontal: data.sx(12)),
          decoration: BoxDecoration(
            color: isDark
                ? AppColors.darkSurface.withValues(alpha: 0.92)
                : const Color(0xFFF7FAF8),
            border: Border.all(color: dividerColor),
            borderRadius: BorderRadius.circular(data.sr(12)),
          ),
          child: Row(
            children: [
              Icon(
                Icons.person_outline,
                color: iconColor,
                size: data.sy(16).clamp(12.0, 16.0),
              ),
              SizedBox(width: data.sx(10)),
              Expanded(
                child: TextField(
                  controller: controller,
                  textCapitalization: TextCapitalization.words,
                  keyboardType: TextInputType.name,
                  cursorColor: AppColors.primaryGrStart,
                  style: TextStyle(
                    color: fieldColor,
                    fontWeight: FontWeight.w500,
                    fontSize: data.sy(12).clamp(11.0, 12.5),
                  ),
                  decoration: InputDecoration(
                    isDense: true,
                    filled: false,
                    hintText: 'Enter your full name',
                    hintStyle: TextStyle(
                      color: hintColor,
                      fontWeight: FontWeight.w400,
                      fontSize: data.sy(12).clamp(11.0, 12.5),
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
        ),
      ],
    );
  }
}

class _TermsToggle extends StatelessWidget {
  const _TermsToggle({
    required this.data,
    required this.isChecked,
    required this.onChanged,
  });

  final ResponsivePageData data;
  final bool isChecked;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final width = data.sx(30).clamp(26.0, 30.0);
    final height = data.sy(16).clamp(14.0, 16.0);
    final knobSize = data.sy(11).clamp(9.0, 11.0);
    final horizontalPadding = (height - knobSize) / 2;

    return GestureDetector(
      onTap: () => onChanged(!isChecked),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        width: width,
        height: height,
        padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
        decoration: BoxDecoration(
          color: AppColors.isDark(context)
              ? const Color(0x332A3932)
              : const Color(0xFFECEDEE),
          borderRadius: BorderRadius.circular(height / 2),
        ),
        child: Align(
          alignment: isChecked ? Alignment.centerRight : Alignment.centerLeft,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            width: knobSize,
            height: knobSize,
            decoration: BoxDecoration(
              color: isChecked
                  ? AppColors.primaryGrStart
                  : (AppColors.isDark(context)
                        ? AppColors.darkMutedText.withValues(alpha: 0.45)
                        : const Color(0xFFC6CCD0)),
              borderRadius: BorderRadius.circular(knobSize / 2),
            ),
          ),
        ),
      ),
    );
  }
}

class _CityDropdownField extends StatelessWidget {
  const _CityDropdownField({
    required this.data,
    required this.selectedCity,
    required this.cities,
    required this.onChanged,
  });

  final ResponsivePageData data;
  final String? selectedCity;
  final List<String> cities;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final titleColor = AppColors.textFor(context);
    final fieldColor = isDark ? AppColors.darkText : const Color(0xFF6B6B6B);
    final hintColor = AppColors.mutedFor(context);
    final iconColor = isDark
        ? AppColors.darkMutedText
        : const Color(0xFFA2A8B7);
    final dividerColor = AppColors.borderFor(context);
    final surfaceColor = isDark
        ? AppColors.darkSurface.withValues(alpha: 0.92)
        : const Color(0xFFF7FAF8);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'City',
          style: TextStyle(
            color: titleColor,
            fontWeight: FontWeight.w600,
            fontSize: data.sy(11).clamp(10.0, 11.5),
          ),
        ),
        SizedBox(height: data.sy(4)),
        DropdownButtonFormField<String>(
          initialValue: selectedCity,
          isExpanded: true,
          isDense: true,
          menuMaxHeight: data.sy(240).clamp(180.0, 280.0),
          borderRadius: BorderRadius.circular(data.sy(12).clamp(10.0, 12.0)),
          dropdownColor: isDark ? AppColors.darkSurfaceElevated : Colors.white,
          icon: Icon(
            Icons.keyboard_arrow_down_rounded,
            color: titleColor,
            size: data.sy(16).clamp(12.0, 16.0),
          ),
          hint: Text(
            'Enter your city',
            style: TextStyle(
              color: hintColor,
              fontWeight: FontWeight.w400,
              fontSize: data.sy(12).clamp(11.0, 12.5),
            ),
          ),
          style: TextStyle(
            color: fieldColor,
            fontWeight: FontWeight.w500,
            fontSize: data.sy(12).clamp(11.0, 12.5),
          ),
          decoration: InputDecoration(
            isDense: true,
            contentPadding: EdgeInsets.symmetric(
              horizontal: data.sx(12),
              vertical: data.sy(12),
            ),
            filled: true,
            fillColor: surfaceColor,
            prefixIcon: Icon(
              Icons.location_city_outlined,
              color: iconColor,
              size: data.sy(16).clamp(12.0, 16.0),
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(data.sr(12)),
              borderSide: BorderSide(color: dividerColor),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(data.sr(12)),
              borderSide: BorderSide(color: dividerColor),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(data.sr(12)),
              borderSide: BorderSide(
                color: AppColors.primaryGrStart,
                width: 1.2,
              ),
            ),
          ),
          items: cities
              .map(
                (city) => DropdownMenuItem<String>(
                  value: city,
                  child: Text(
                    city,
                    style: TextStyle(
                      color: fieldColor,
                      fontWeight: FontWeight.w400,
                      fontSize: data.sy(12).clamp(11.0, 12.5),
                    ),
                  ),
                ),
              )
              .toList(),
          onChanged: onChanged,
        ),
      ],
    );
  }
}
