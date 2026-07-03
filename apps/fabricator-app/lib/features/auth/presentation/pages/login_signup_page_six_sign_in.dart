import 'package:app/core/di/injector.dart';
import 'package:app/core/router/app_router.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/auth/domain/entities/auth_sign_up_draft.dart';
import 'package:app/features/auth/domain/usecases/load_auth_sign_up_draft_usecase.dart';
import 'package:app/features/auth/domain/usecases/save_auth_sign_up_draft_usecase.dart';
import 'package:app/features/auth/presentation/cubit/auth_sign_in_cubit.dart';
import 'package:app/shared/widgets/responsive_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

class LoginSignupPageSixSignIn extends StatefulWidget {
  const LoginSignupPageSixSignIn({super.key});

  @override
  State<LoginSignupPageSixSignIn> createState() =>
      _LoginSignupPageSixSignInState();
}

class _LoginSignupPageSixSignInState extends State<LoginSignupPageSixSignIn> {
  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  late final LoadAuthSignUpDraftUseCase _loadDraft =
      getIt<LoadAuthSignUpDraftUseCase>();
  late final SaveAuthSignUpDraftUseCase _saveDraft =
      getIt<SaveAuthSignUpDraftUseCase>();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final _phoneFormatter = _PakistanPhoneFormatter();
  bool _obscurePassword = true;
  bool _hasAcceptedTerms = true;

  bool get _canLogin =>
      _hasAcceptedTerms &&
      _phoneController.text.replaceAll(RegExp(r'\D'), '').length == 10 &&
      _passwordController.text.trim().isNotEmpty;

  @override
  void dispose() {
    _phoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    if (!_canLogin) return;
    final localPhone = _phoneController.text.replaceAll(RegExp(r'\D'), '');
    await context.read<AuthSignInCubit>().signIn(
      tenDigitLocalPhone: localPhone,
      password: _passwordController.text.trim(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<AuthSignInCubit>(),
      child: BlocConsumer<AuthSignInCubit, AuthSignInState>(
        listener: (context, state) {
          final navigation = state.navigation;
          if (navigation != null) {
            context.read<AuthSignInCubit>().clearNavigation();
            context.goNamed(navigation.routeName, extra: navigation.arguments);
          }
        },
        builder: (context, state) {
          final isLoading = state.status == AuthSignInStatus.submitting;
          final errorMessage = state.errorMessage ?? '';
          final canLogin = _canLogin && !isLoading;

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
              final keyboardShift = keyboardInset;
              final topBlockTop = (data.sy(89) - (keyboardShift * 0.55)).clamp(
                8.0,
                98.0,
              );
              final topBlockHeight = data.sy(190).clamp(150.0, 190.0);
              final desiredCardHeight = data.sy(400).clamp(340.0, 440.0);
              final cardTopMin = topBlockTop + topBlockHeight + data.sy(16);
              const cardBottomGap = 24.0;
              final cardHeight = data.fitHeight(
                preferredHeight: desiredCardHeight,
                top: cardTopMin,
                minHeight: 280.0,
                bottomSpacing: cardBottomGap,
              );
              final cardTop = data.fitTop(
                preferredTop: data.sy(498) - keyboardShift,
                childHeight: cardHeight,
                minTop: cardTopMin,
                bottomSpacing: cardBottomGap,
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
                  AnimatedPositioned(
                    duration: const Duration(milliseconds: 180),
                    curve: Curves.easeOutCubic,
                    top: topBlockTop,
                    left: data.sx(32),
                    child: SizedBox(
                      width: data.sx(311),
                      child: Column(
                        children: [
                          SizedBox(
                            width: data.sy(74).clamp(58.0, 74.0),
                            height: data.sy(74).clamp(58.0, 74.0),
                            child: Image.asset(
                              'assets/images/ls_page_3_logo.png',
                              fit: BoxFit.contain,
                              errorBuilder: (context, error, stackTrace) {
                                return Container(
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.2),
                                    shape: BoxShape.circle,
                                  ),
                                  alignment: Alignment.center,
                                  child: Icon(
                                    Icons.shield_rounded,
                                    color: Colors.white,
                                    size: data.sr(30).clamp(22.0, 30.0),
                                  ),
                                );
                              },
                            ),
                          ),
                          SizedBox(height: data.sy(15)),
                          Text(
                            'Login to Estimates',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                              fontSize: data.sy(22).clamp(18.0, 22.0),
                              height: 32 / 22,
                            ),
                          ),
                          SizedBox(height: data.sy(3)),
                          Text(
                            'Enter your phone number and password to access your fabricator dashboard.',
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
                  AnimatedPositioned(
                    duration: const Duration(milliseconds: 180),
                    curve: Curves.easeOutCubic,
                    top: cardTop,
                    left: data.sx(10),
                    child: Container(
                      width: data.sx(353),
                      height: cardHeight,
                      padding: EdgeInsets.fromLTRB(
                        data.sx(21),
                        data.sy(15),
                        data.sx(21),
                        data.sy(15),
                      ),
                      decoration: BoxDecoration(
                        color: cardColor,
                        border: Border.all(color: cardBorder),
                        borderRadius: BorderRadius.circular(data.sy(25)),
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
                                    children: [
                                      Text.rich(
                                        TextSpan(
                                          style: TextStyle(
                                            color: secondaryColor,
                                            fontWeight: FontWeight.w400,
                                            fontSize: data
                                                .sy(14)
                                                .clamp(11.0, 14.0),
                                            height: 24 / 14,
                                          ),
                                          children: [
                                            const TextSpan(
                                              text: 'Don’t have an account? ',
                                            ),
                                            WidgetSpan(
                                              alignment:
                                                  PlaceholderAlignment.baseline,
                                              baseline: TextBaseline.alphabetic,
                                              child: GestureDetector(
                                                onTap: () async {
                                                  await _saveDraft(
                                                    _loadDraft().copyWith(
                                                      role: AuthUserRole
                                                          .fabricator,
                                                    ),
                                                  );
                                                  if (!context.mounted) return;
                                                  context.goNamed(
                                                    AppRouter
                                                        .loginSignupThreeSignUpForm,
                                                  );
                                                },
                                                child: Text(
                                                  'Sign Up',
                                                  style: TextStyle(
                                                    color: const Color(
                                                      0xFF2F7C5C,
                                                    ),
                                                    fontWeight: FontWeight.w500,
                                                    fontSize: data
                                                        .sy(14)
                                                        .clamp(11.0, 14.0),
                                                    height: 24 / 14,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      SizedBox(height: data.sy(25)),
                                      _SignInInputField(
                                        data: data,
                                        label: 'Phone Number',
                                        hint: '300-0000-000',
                                        controller: _phoneController,
                                        prefixText: '+92',
                                        keyboardType: TextInputType.phone,
                                        inputFormatters: <TextInputFormatter>[
                                          FilteringTextInputFormatter
                                              .digitsOnly,
                                          _phoneFormatter,
                                        ],
                                        onChanged: (_) {
                                          setState(() {});
                                          context
                                              .read<AuthSignInCubit>()
                                              .clearError();
                                        },
                                      ),
                                      SizedBox(height: data.sy(25)),
                                      _SignInInputField(
                                        data: data,
                                        label: 'Password',
                                        hint: '',
                                        controller: _passwordController,
                                        prefixSvg:
                                            _SignInInputField.passwordSvg,
                                        obscureText: _obscurePassword,
                                        obscuringCharacter: '*',
                                        suffixIcon: _obscurePassword
                                            ? Icons.visibility_outlined
                                            : Icons.visibility_off_outlined,
                                        onSuffixTap: () {
                                          setState(() {
                                            _obscurePassword =
                                                !_obscurePassword;
                                          });
                                        },
                                        onChanged: (_) {
                                          setState(() {});
                                          context
                                              .read<AuthSignInCubit>()
                                              .clearError();
                                        },
                                      ),
                                      if (errorMessage.isNotEmpty) ...[
                                        SizedBox(height: data.sy(12)),
                                        Align(
                                          alignment: Alignment.centerLeft,
                                          child: Text(
                                            errorMessage,
                                            style: TextStyle(
                                              color: const Color(0xFFD13E3E),
                                              fontWeight: FontWeight.w500,
                                              fontSize: data
                                                  .sy(11)
                                                  .clamp(9.0, 11.0),
                                            ),
                                          ),
                                        ),
                                      ],
                                      SizedBox(height: data.sy(25)),
                                      Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          _MiniToggle(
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
                                                      .clamp(10.0, 12.0),
                                                  height: 16 / 12,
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
                              SizedBox(height: data.sy(25).clamp(16.0, 25.0)),
                              SizedBox(
                                width: constraints.maxWidth,
                                height: data.sy(50).clamp(44.0, 50.0),
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.centerLeft,
                                      end: Alignment.centerRight,
                                      colors: canLogin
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
                                      onTap: canLogin ? _signIn : null,
                                      child: Center(
                                        child: isLoading
                                            ? const SizedBox(
                                                width: 22,
                                                height: 22,
                                                child:
                                                    CircularProgressIndicator(
                                                      color: Colors.white,
                                                      strokeWidth: 2.5,
                                                    ),
                                              )
                                            : Text(
                                                'Log in',
                                                style: TextStyle(
                                                  color: canLogin
                                                      ? const Color(0xFFF0F5F3)
                                                      : const Color(0xFFDCE5E1),
                                                  fontWeight: FontWeight.w600,
                                                  fontSize: data
                                                      .sy(14)
                                                      .clamp(12.0, 14.0),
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
        },
      ),
    );
  }
}

class _MiniToggle extends StatelessWidget {
  const _MiniToggle({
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
    final knob = data.sy(11).clamp(9.0, 11.0);
    final pad = (height - knob) / 2;
    final isDark = AppColors.isDark(context);

    return GestureDetector(
      onTap: () => onChanged(!isChecked),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: width,
        height: height,
        padding: EdgeInsets.symmetric(horizontal: pad),
        decoration: BoxDecoration(
          color: isDark ? const Color(0x332A3932) : const Color(0x1A7A8391),
          borderRadius: BorderRadius.circular(height / 2),
        ),
        child: Align(
          alignment: isChecked ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            width: knob,
            height: knob,
            decoration: BoxDecoration(
              color: AppColors.primaryGrStart,
              borderRadius: BorderRadius.circular(knob / 2),
            ),
          ),
        ),
      ),
    );
  }
}

class _SignInInputField extends StatelessWidget {
  const _SignInInputField({
    required this.data,
    required this.label,
    required this.hint,
    required this.controller,
    this.prefixText,
    this.prefixSvg,
    this.suffixIcon,
    this.onSuffixTap,
    this.keyboardType,
    this.inputFormatters,
    this.obscureText = false,
    this.obscuringCharacter = '•',
    this.onChanged,
  });

  final ResponsivePageData data;
  final String label;
  final String hint;
  final TextEditingController controller;
  final String? prefixText;
  final String? prefixSvg;
  final IconData? suffixIcon;
  final VoidCallback? onSuffixTap;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final bool obscureText;
  final String obscuringCharacter;
  final ValueChanged<String>? onChanged;

  static const passwordSvg =
      '''<svg xmlns="http://www.w3.org/2000/svg" width="200" height="200" viewBox="0 0 24 24"><path fill="#979797" d="m10.758 11.828l7.849-7.849l1.414 1.414l-1.414 1.414l2.474 2.475l-1.414 1.415l-2.475-2.475l-1.414 1.414l2.121 2.121l-1.414 1.414l-2.121-2.12l-2.192 2.191a5.002 5.002 0 0 1-7.708 6.293a5 5 0 0 1 6.294-7.707Zm-.637 6.293A3 3 0 1 0 5.88 13.88a3 3 0 0 0 4.242 4.242Z"/></svg>''';

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final titleColor = AppColors.textFor(context);
    final fieldColor = isDark ? AppColors.darkText : const Color(0xFF646464);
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
            fontSize: data.sy(12).clamp(10.0, 12.0),
            height: 16 / 12,
          ),
        ),
        SizedBox(height: data.sy(8)),
        Container(
          height: data.sy(46).clamp(44.0, 50.0),
          padding: EdgeInsets.symmetric(horizontal: data.sx(12)),
          decoration: BoxDecoration(
            color: surfaceColor,
            borderRadius: BorderRadius.circular(data.sr(12)),
            border: Border.all(color: dividerColor),
          ),
          child: Row(
            children: [
              if (prefixText != null) ...[
                Text(
                  prefixText!,
                  style: TextStyle(
                    color: fieldColor,
                    fontWeight: FontWeight.w500,
                    fontSize: data.sy(14).clamp(12.0, 14.0),
                  ),
                ),
                SizedBox(width: data.sx(4)),
                Icon(
                  Icons.keyboard_arrow_down,
                  color: hintColor,
                  size: data.sy(16).clamp(12.0, 16.0),
                ),
                SizedBox(width: data.sx(8)),
                Container(width: 1, height: data.sy(18), color: dividerColor),
                SizedBox(width: data.sx(10)),
              ] else if (prefixSvg != null) ...[
                SizedBox(
                  width: data.sy(16).clamp(12.0, 16.0),
                  height: data.sy(16).clamp(12.0, 16.0),
                  child: SvgPicture.string(
                    prefixSvg!,
                    fit: BoxFit.contain,
                    colorFilter: ColorFilter.mode(iconColor, BlendMode.srcIn),
                  ),
                ),
                SizedBox(width: data.sx(10)),
              ],
              Expanded(
                child: TextField(
                  controller: controller,
                  keyboardType: keyboardType,
                  inputFormatters: inputFormatters,
                  obscureText: obscureText,
                  obscuringCharacter: obscuringCharacter,
                  onChanged: onChanged,
                  cursorColor: AppColors.primaryGrStart,
                  style: TextStyle(
                    color: fieldColor,
                    fontWeight: FontWeight.w500,
                    fontSize: data.sy(14).clamp(12.0, 14.0),
                  ),
                  decoration: InputDecoration(
                    isDense: true,
                    filled: false,
                    fillColor: Colors.transparent,
                    hintText: hint.isEmpty ? null : hint,
                    hintStyle: TextStyle(
                      color: hintColor,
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
              if (suffixIcon != null && onSuffixTap != null)
                IconButton(
                  onPressed: onSuffixTap,
                  style: IconButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(32, 32),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  icon: Icon(
                    suffixIcon,
                    color: iconColor,
                    size: data.sy(20).clamp(18.0, 20.0),
                  ),
                ),
            ],
          ),
        ),
      ],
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
