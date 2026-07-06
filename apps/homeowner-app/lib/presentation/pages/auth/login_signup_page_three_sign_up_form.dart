import 'dart:math' as math;

import 'package:app/app/router/app_router.dart';
import 'package:app/features/auth/application/models/sign_up_flow.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/shared/widgets/legal_dialog.dart';
import 'package:app/shared/presentation/responsive_page.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

class LoginSignupPageThreeSignUpForm extends StatefulWidget {
  const LoginSignupPageThreeSignUpForm({super.key});

  @override
  State<LoginSignupPageThreeSignUpForm> createState() =>
      _LoginSignupPageThreeSignUpFormState();
}

class _LoginSignupPageThreeSignUpFormState
    extends State<LoginSignupPageThreeSignUpForm> {
  bool _hasAcceptedTerms = true;
  bool _attemptedSubmit = false;
  String? _selectedCity;
  final TextEditingController _fullNameController = TextEditingController();

  static const List<String> _pakistanCities = [
    'Lahore',
    'Islamabad',
    'Karachi',
  ];

  static const _designWidth = 375.0;
  static const _designHeight = 962.0;

  String? get _nameError {
    if (!_attemptedSubmit) return null;
    if (_fullNameController.text.trim().isEmpty) {
      return 'Please enter your full name.';
    }
    return null;
  }

  String? get _cityError {
    if (!_attemptedSubmit) return null;
    final city = _selectedCity?.trim();
    if (city == null || city.isEmpty) {
      return 'Please select your city.';
    }
    return null;
  }

  void _onSignInTap() {
    Navigator.of(context).pushReplacementNamed(AppRouter.loginSignupSixSignIn);
  }

  void _showLegalDialog(String title) => showLegalDialog(context, title);

  @override
  void dispose() {
    _fullNameController.dispose();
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
        final keyboardShift = 0.0;
        final headerWidth = (data.width * 0.78).clamp(280.0, 460.0);
        final headerLeft = (data.width - headerWidth) / 2;
        final formWidth = homeOwnerConstrainedContentWidth(
          data,
          phoneWidthFactor: 0.9,
          tabletWidthFactor: 0.56,
          minWidth: 320.0,
          maxWidth: 520.0,
        );
        final formLeft = (data.width - formWidth) / 2;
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

        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) {
              Navigator.of(
                context,
              ).pushReplacementNamed(AppRouter.loginSignupOne);
            }
          },
          child: Stack(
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
              if (isDark)
                const Positioned.fill(
                  child: IgnorePointer(
                    child: ColoredBox(color: Color(0x42000000)),
                  ),
                ),
              // Back button — top left (icon only, no border / background)
              Positioned(
                top:
                    MediaQuery.viewPaddingOf(context).top +
                    data.sy(54).clamp(44.0, 60.0),
                left: data.sx(20),
                child: IconButton(
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  onPressed: () => Navigator.of(
                    context,
                  ).pushReplacementNamed(AppRouter.loginSignupOne),
                  icon: Icon(
                    Icons.arrow_back_ios_new_rounded,
                    color: Colors.white,
                    size: data.sr(22).clamp(18.0, 24.0),
                  ),
                ),
              ),
              AnimatedPositioned(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOutCubic,
                top: topBlockTop,
                left: headerLeft,
                child: SizedBox(
                  width: headerWidth,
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
                left: formLeft,
                child: Container(
                  width: formWidth,
                  height: formHeight,
                  padding: EdgeInsets.fromLTRB(
                    data.sx(21),
                    data.sy(15),
                    data.sx(21),
                    data.sy(6).clamp(4.0, 8.0),
                  ),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.darkSurface : Colors.white,
                    borderRadius: BorderRadius.circular(data.sy(25)),
                    border: Border.all(
                      color: isDark
                          ? AppColors.darkBorder
                          : const Color(0xFFD7D7D7),
                    ),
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
                                            color: isDark
                                                ? AppColors.darkMutedText
                                                : const Color(0xFF9C9C9C),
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
                                  SizedBox(
                                    height: data.sy(25).clamp(20.0, 28.0),
                                  ),
                                  _NameInputField(
                                    data: data,
                                    controller: _fullNameController,
                                    errorText: _nameError,
                                    onChanged: (_) => setState(() {}),
                                  ),
                                  SizedBox(
                                    height: data.sy(25).clamp(20.0, 28.0),
                                  ),
                                  _CityDropdownField(
                                    data: data,
                                    selectedCity: _selectedCity,
                                    cities: _pakistanCities,
                                    errorText: _cityError,
                                    onChanged: (value) {
                                      setState(() {
                                        _selectedCity = value;
                                      });
                                    },
                                  ),
                                  SizedBox(
                                    height: data.sy(25).clamp(20.0, 28.0),
                                  ),
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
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
                                              color: isDark
                                                  ? AppColors.darkText
                                                  : const Color(0xFF2C2C2C),
                                              fontWeight: FontWeight.w400,
                                              fontSize: data
                                                  .sy(12)
                                                  .clamp(9.0, 10.5),
                                              height: 1.25,
                                            ),
                                            children: [
                                              const TextSpan(
                                                text:
                                                    'By continuing, you agree to our ',
                                              ),
                                              TextSpan(
                                                text: 'Terms Conditions',
                                                style: const TextStyle(
                                                  color: Color(0xFF2F7C5C),
                                                ),
                                                recognizer:
                                                    TapGestureRecognizer()
                                                      ..onTap = () =>
                                                          _showLegalDialog(
                                                            'Terms Conditions',
                                                          ),
                                              ),
                                              const TextSpan(text: ' and '),
                                              TextSpan(
                                                text: 'Privacy Policy.',
                                                style: const TextStyle(
                                                  color: Color(0xFF2F7C5C),
                                                ),
                                                recognizer:
                                                    TapGestureRecognizer()
                                                      ..onTap = () =>
                                                          _showLegalDialog(
                                                            'Privacy Policy',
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
                                borderRadius: BorderRadius.circular(
                                  data.sy(14),
                                ),
                              ),
                              child: Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(
                                    data.sy(14),
                                  ),
                                  onTap: canProceed
                                      ? () {
                                          final trimmedName =
                                              _fullNameController.text.trim();
                                          final city = _selectedCity?.trim();

                                          final fieldsOk =
                                              trimmedName.isNotEmpty &&
                                              city != null &&
                                              city.isNotEmpty;

                                          setState(() {
                                            _attemptedSubmit = true;
                                          });

                                          if (!fieldsOk) return;

                                          SignUpFlow.instance.setFullName(
                                            trimmedName,
                                          );
                                          SignUpFlow.instance.setCity(city);
                                          Navigator.of(
                                            context,
                                          ).pushReplacementNamed(
                                            AppRouter
                                                .loginSignupFourPhoneNumber,
                                            arguments: const {'flow': 'signup'},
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
          ), // Stack
        ); // PopScope
      },
    );
  }
}

class _NameInputField extends StatelessWidget {
  const _NameInputField({
    required this.data,
    required this.controller,
    this.errorText,
    this.onChanged,
  });

  final ResponsivePageData data;
  final TextEditingController controller;
  final String? errorText;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Your name',
          style: TextStyle(
            color: isDark ? AppColors.darkText : const Color(0xFF252233),
            fontWeight: FontWeight.w600,
            fontSize: data.sy(11).clamp(10.0, 11.5),
          ),
        ),
        SizedBox(height: data.sy(4)),
        Container(
          padding: EdgeInsets.only(bottom: data.sy(2)),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: isDark ? AppColors.darkBorder : const Color(0xFFD7D7D7),
              ),
            ),
          ),
          child: Row(
            children: [
              Icon(
                Icons.person_outline,
                color: isDark
                    ? AppColors.darkMutedText
                    : const Color(0xFFA2A8B7),
                size: data.sy(16).clamp(12.0, 16.0),
              ),
              SizedBox(width: data.sx(10)),
              Expanded(
                child: TextField(
                  controller: controller,
                  textCapitalization: TextCapitalization.words,
                  keyboardType: TextInputType.name,
                  onChanged: onChanged,
                  style: TextStyle(
                    color: isDark
                        ? AppColors.darkText
                        : const Color(0xFF6B6B6B),
                    fontWeight: FontWeight.w400,
                    fontSize: data.sy(12).clamp(11.0, 12.5),
                  ),
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: 'Enter your full name',
                    hintStyle: TextStyle(
                      color: isDark
                          ? AppColors.darkMutedText
                          : const Color(0xFFC8C8C8),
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
        if (errorText != null) ...[
          SizedBox(height: data.sy(6).clamp(4.0, 7.0)),
          Text(
            errorText!,
            style: TextStyle(
              color: const Color(0xFFD13E3E),
              fontWeight: FontWeight.w500,
              fontSize: data.sy(11).clamp(9.0, 11.0),
            ),
          ),
        ],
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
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
          color: isDark ? AppColors.darkBorder : const Color(0xFFECEDEE),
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
                  ? const Color(0xFF3F8566)
                  : const Color(0xFFC6CCD0),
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
    this.errorText,
  });

  final ResponsivePageData data;
  final String? selectedCity;
  final List<String> cities;
  final ValueChanged<String?> onChanged;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'City',
          style: TextStyle(
            color: isDark ? AppColors.darkText : const Color(0xFF252233),
            fontWeight: FontWeight.w600,
            fontSize: data.sy(11).clamp(10.0, 11.5),
          ),
        ),
        SizedBox(height: data.sy(4)),
        DropdownButtonFormField<String>(
          key: ValueKey<String?>(selectedCity),
          initialValue: selectedCity,
          isExpanded: true,
          isDense: true,
          menuMaxHeight: data.sy(240).clamp(180.0, 280.0),
          borderRadius: BorderRadius.circular(data.sy(12).clamp(10.0, 12.0)),
          dropdownColor: isDark ? AppColors.darkSurface : Colors.white,
          icon: Icon(
            Icons.keyboard_arrow_down_rounded,
            color: isDark ? AppColors.darkMutedText : Colors.black,
            size: data.sy(16).clamp(12.0, 16.0),
          ),
          hint: Text(
            'Enter your city',
            style: TextStyle(
              color: isDark ? AppColors.darkMutedText : const Color(0xFF9CA3AF),
              fontWeight: FontWeight.w400,
              fontSize: data.sy(12).clamp(11.0, 12.5),
            ),
          ),
          style: TextStyle(
            color: isDark ? AppColors.darkText : const Color(0xFF6B6B6B),
            fontWeight: FontWeight.w400,
            fontSize: data.sy(12).clamp(11.0, 12.5),
          ),
          decoration: InputDecoration(
            isDense: true,
            contentPadding: EdgeInsets.symmetric(
              horizontal: data.sx(0),
              vertical: data.sy(10),
            ),
            prefixIcon: Icon(
              Icons.location_city_outlined,
              color: isDark ? AppColors.darkMutedText : const Color(0xFFA2A8B7),
              size: data.sy(16).clamp(12.0, 16.0),
            ),
            border: UnderlineInputBorder(
              borderSide: BorderSide(
                color: isDark ? AppColors.darkBorder : const Color(0xFFD7D7D7),
              ),
            ),
            enabledBorder: UnderlineInputBorder(
              borderSide: BorderSide(
                color: isDark ? AppColors.darkBorder : const Color(0xFFD7D7D7),
              ),
            ),
            focusedBorder: UnderlineInputBorder(
              borderSide: BorderSide(
                color: isDark ? AppColors.darkBorder : const Color(0xFFD7D7D7),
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
                      color: isDark
                          ? AppColors.darkText
                          : const Color(0xFF6B6B6B),
                      fontWeight: FontWeight.w400,
                      fontSize: data.sy(12).clamp(11.0, 12.5),
                    ),
                  ),
                ),
              )
              .toList(),
          onChanged: onChanged,
        ),
        if (errorText != null) ...[
          SizedBox(height: data.sy(6).clamp(4.0, 7.0)),
          Text(
            errorText!,
            style: TextStyle(
              color: const Color(0xFFD13E3E),
              fontWeight: FontWeight.w500,
              fontSize: data.sy(11).clamp(9.0, 11.0),
            ),
          ),
        ],
      ],
    );
  }
}
