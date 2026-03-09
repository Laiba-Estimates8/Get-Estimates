import 'dart:math' as math;

import 'package:app/app/router/app_router.dart';
import 'package:app/core/auth/sign_up_flow.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class LoginSignupPageThreeSignUpForm extends StatefulWidget {
  const LoginSignupPageThreeSignUpForm({super.key});

  @override
  State<LoginSignupPageThreeSignUpForm> createState() =>
      _LoginSignupPageThreeSignUpFormState();
}

class _LoginSignupPageThreeSignUpFormState
    extends State<LoginSignupPageThreeSignUpForm> {
  bool _hasAcceptedTerms = false;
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

  void _onSignInTap() {
    // Placeholder: route will be connected when target screen is finalized.
    debugPrint('Sign In tapped');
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
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [Color(0xFF4C8F70), Color(0xFF3A7057)],
        ),
      ),
      builder: (context, data) {
        final topBlockTop = data.sy(89).clamp(60.0, 110.0);
        final topBlockHeight = data.sy(193).clamp(150.0, 193.0);
        final desiredFormHeight = data.sy(480.0).clamp(320.0, 480.0);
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
            ? data.sy(326.96).clamp(formTopMin, formTopMax)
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
            Positioned(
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
            Positioned(
              top: formTop,
              left: data.sx(16),
              child: Container(
                width: data.sx(343),
                height: formHeight,
                padding: EdgeInsets.fromLTRB(
                  data.sx(14),
                  data.sy(12),
                  data.sx(14),
                  data.sy(2).clamp(0.0, 4.0),
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(data.sy(16)),
                  border: Border.all(color: const Color(0xFFD7D7D7)),
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return Column(
                      children: [
                        Flexible(
                          fit: FlexFit.loose,
                          child: SingleChildScrollView(
                            physics: const BouncingScrollPhysics(),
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
                                          color: const Color(0xFF9C9C9C),
                                          fontWeight: FontWeight.w400,
                                          fontSize: data
                                              .sy(14)
                                              .clamp(12.0, 14.0),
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
                                                .sy(14)
                                                .clamp(12.0, 14.0),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                SizedBox(
                                  height: data.sy(10).clamp(6.0, 14.0) + 10.0,
                                ),
                                _NameInputField(
                                  data: data,
                                  controller: _fullNameController,
                                ),
                                SizedBox(height: data.sy(9).clamp(6.0, 10.0)),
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
                                SizedBox(height: data.sy(9).clamp(6.0, 10.0)),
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
                                SizedBox(height: data.sy(9).clamp(6.0, 10.0)),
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
                                SizedBox(height: data.sy(10).clamp(8.0, 12.0)),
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
                                            color: const Color(0xFF2C2C2C),
                                            fontWeight: FontWeight.w400,
                                            fontSize: data
                                                .sy(12)
                                                .clamp(10.0, 12.0),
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
                        SizedBox(height: data.sy(10).clamp(8.0, 12.0)),
                        SizedBox(
                          height: data.sy(42).clamp(38.0, 44.0),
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
                              borderRadius: BorderRadius.circular(data.sy(10)),
                            ),
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(
                                  data.sy(10),
                                ),
                                onTap: canProceed
                                    ? () {
                                        SignUpFlow.instance.setFullName(
                                          _fullNameController.text,
                                        );
                                        Navigator.of(
                                          context,
                                        ).pushReplacementNamed(
                                          AppRouter.loginSignupFourPhoneNumber,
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
                                      fontSize: data.sy(16).clamp(13.0, 16.0),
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: const Color(0xFF252233),
            fontWeight: FontWeight.w600,
            fontSize: data.sy(13).clamp(11.0, 13.0),
          ),
        ),
        SizedBox(height: data.sy(4)),
        Container(
          padding: EdgeInsets.only(bottom: data.sy(5)),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: Color(0xFFD7D7D7))),
          ),
          child: Row(
            children: [
              SizedBox(
                width: data.sy(16).clamp(12.0, 16.0),
                height: data.sy(16).clamp(12.0, 16.0),
                child: SvgPicture.string(_passwordSvg, fit: BoxFit.contain),
              ),
              SizedBox(width: data.sx(10)),
              Expanded(
                child: TextField(
                  controller: controller,
                  obscureText: obscureText,
                  obscuringCharacter: '*',
                  onChanged: onChanged,
                  style: TextStyle(
                    color: const Color(0xFF6B6B6B),
                    fontWeight: FontWeight.w400,
                    fontSize: data.sy(14).clamp(12.0, 14.0),
                  ),
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: hintText,
                    hintStyle: TextStyle(
                      color: const Color(0xFF6B6B6B),
                      fontWeight: FontWeight.w400,
                      fontSize: data.sy(14).clamp(12.0, 14.0),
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
                  color: const Color(0xFFA2A8B7),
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Your name',
          style: TextStyle(
            color: const Color(0xFF252233),
            fontWeight: FontWeight.w600,
            fontSize: data.sy(13).clamp(11.0, 13.0),
          ),
        ),
        SizedBox(height: data.sy(4)),
        Container(
          padding: EdgeInsets.only(bottom: data.sy(2)),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: Color(0xFFD7D7D7))),
          ),
          child: Row(
            children: [
              Icon(
                Icons.person_outline,
                color: const Color(0xFFA2A8B7),
                size: data.sy(16).clamp(12.0, 16.0),
              ),
              SizedBox(width: data.sx(10)),
              Expanded(
                child: TextField(
                  controller: controller,
                  textCapitalization: TextCapitalization.words,
                  keyboardType: TextInputType.name,
                  style: TextStyle(
                    color: const Color(0xFF6B6B6B),
                    fontWeight: FontWeight.w400,
                    fontSize: data.sy(14).clamp(12.0, 14.0),
                  ),
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: 'Enter your full name',
                    hintStyle: TextStyle(
                      color: const Color(0xFFC8C8C8),
                      fontWeight: FontWeight.w400,
                      fontSize: data.sy(14).clamp(12.0, 14.0),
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
    final width = data.sx(34).clamp(30.0, 34.0);
    final height = data.sy(18).clamp(16.0, 18.0);
    final knobSize = data.sy(14).clamp(12.0, 14.0);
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
          color: const Color(0xFFECEDEE),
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
  });

  final ResponsivePageData data;
  final String? selectedCity;
  final List<String> cities;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'City',
          style: TextStyle(
            color: const Color(0xFF252233),
            fontWeight: FontWeight.w600,
            fontSize: data.sy(13).clamp(11.0, 13.0),
          ),
        ),
        SizedBox(height: data.sy(4)),
        Container(
          padding: EdgeInsets.only(bottom: data.sy(2)),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: Color(0xFFD7D7D7))),
          ),
          child: Row(
            children: [
              Icon(
                Icons.location_city_outlined,
                color: const Color(0xFFA2A8B7),
                size: data.sy(16).clamp(12.0, 16.0),
              ),
              SizedBox(width: data.sx(10)),
              Expanded(
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: selectedCity,
                    isExpanded: true,
                    isDense: true,
                    menuMaxHeight: data.sy(240).clamp(180.0, 280.0),
                    icon: Icon(
                      Icons.keyboard_arrow_down,
                      color: const Color(0xFFA2A8B7),
                      size: data.sy(16).clamp(12.0, 16.0),
                    ),
                    hint: Text(
                      'Enter your city',
                      style: TextStyle(
                        color: const Color(0xFFC8C8C8),
                        fontWeight: FontWeight.w400,
                        fontSize: data.sy(14).clamp(12.0, 14.0),
                      ),
                    ),
                    style: TextStyle(
                      color: const Color(0xFF6B6B6B),
                      fontWeight: FontWeight.w400,
                      fontSize: data.sy(14).clamp(12.0, 14.0),
                    ),
                    items: cities
                        .map(
                          (city) => DropdownMenuItem<String>(
                            value: city,
                            child: Text(city),
                          ),
                        )
                        .toList(),
                    onChanged: onChanged,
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
