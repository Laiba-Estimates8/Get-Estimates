import 'package:app/app/router/app_router.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class ChangePasswordPage extends StatefulWidget {
  const ChangePasswordPage({super.key});

  @override
  State<ChangePasswordPage> createState() => _ChangePasswordPageState();
}

class _ChangePasswordPageState extends State<ChangePasswordPage> {
  static const _designWidth = 375.0;
  static const _designHeight = 812.0;
  final TextEditingController _newPasswordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();
  late final ValueNotifier<bool> _canConfirmNotifier;
  bool _obscureNewPassword = true;
  bool _obscureConfirmPassword = true;

  @override
  void initState() {
    super.initState();
    _canConfirmNotifier = ValueNotifier<bool>(false);
    _newPasswordController.addListener(_updateCanConfirm);
    _confirmPasswordController.addListener(_updateCanConfirm);
  }

  void _updateCanConfirm() {
    final canConfirm =
        _newPasswordController.text.isNotEmpty &&
        _confirmPasswordController.text.isNotEmpty;
    if (_canConfirmNotifier.value != canConfirm) {
      _canConfirmNotifier.value = canConfirm;
    }
  }

  @override
  void dispose() {
    _newPasswordController.removeListener(_updateCanConfirm);
    _confirmPasswordController.removeListener(_updateCanConfirm);
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    _canConfirmNotifier.dispose();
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
        final keyboardShift = 0.0;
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
        final topBlockTop = (data.sy(152) - (keyboardShift * 0.25)).clamp(
          84.0,
          165.0,
        );
        final topBlockHeight = data.sy(190).clamp(150.0, 205.0);
        final desiredCardHeight = data.sy(272).clamp(230.0, 320.0);
        final cardTopMin = topBlockTop + topBlockHeight + data.sy(16);
        final cardHeight = data.fitHeight(
          preferredHeight: desiredCardHeight,
          top: cardTopMin,
          minHeight: 205.0,
        );
        final cardTop = data.fitTop(
          preferredTop: data.sy(349) - keyboardShift,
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
                    Icon(
                      Icons.vpn_key_rounded,
                      color: Colors.white,
                      size: data.sy(66).clamp(52.0, 66.0),
                    ),
                    SizedBox(height: data.sy(4)),
                    Text(
                      'Create new password',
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
                      'Please set your new password to\nsecure your account.',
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
              left: cardLeft,
              child: Container(
                width: cardWidth,
                height: cardHeight,
                padding: EdgeInsets.fromLTRB(
                  data.sx(20),
                  data.sy(20),
                  data.sx(20),
                  data.sy(20),
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: const Color(0xFFD7D7D7)),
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
                                _PasswordField(
                                  data: data,
                                  label: 'New password',
                                  hint: '***********',
                                  controller: _newPasswordController,
                                  obscureText: _obscureNewPassword,
                                  onToggle: () {
                                    setState(() {
                                      _obscureNewPassword =
                                          !_obscureNewPassword;
                                    });
                                  },
                                ),
                                SizedBox(height: data.sy(20).clamp(14.0, 20.0)),
                                _PasswordField(
                                  data: data,
                                  label: 'Confirm password',
                                  hint: '***********',
                                  controller: _confirmPasswordController,
                                  obscureText: _obscureConfirmPassword,
                                  onToggle: () {
                                    setState(() {
                                      _obscureConfirmPassword =
                                          !_obscureConfirmPassword;
                                    });
                                  },
                                ),
                              ],
                            ),
                          ),
                        ),
                        SizedBox(height: data.sy(18).clamp(12.0, 18.0)),
                        ValueListenableBuilder<bool>(
                          valueListenable: _canConfirmNotifier,
                          builder: (context, canConfirm, _) {
                            return SizedBox(
                              width: constraints.maxWidth,
                              height: data.sy(50).clamp(44.0, 50.0),
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.centerLeft,
                                    end: Alignment.centerRight,
                                    colors: canConfirm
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
                                    onTap: canConfirm
                                        ? () {
                                            Navigator.of(
                                              context,
                                            ).pushReplacementNamed(
                                              AppRouter.loginSignupSixSignIn,
                                            );
                                          }
                                        : null,
                                    child: Center(
                                      child: Text(
                                        'Confirm',
                                        style: TextStyle(
                                          color: canConfirm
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
                            );
                          },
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

class _PasswordField extends StatelessWidget {
  const _PasswordField({
    required this.data,
    required this.label,
    required this.hint,
    required this.controller,
    required this.obscureText,
    required this.onToggle,
  });

  final ResponsivePageData data;
  final String label;
  final String hint;
  final TextEditingController controller;
  final bool obscureText;
  final VoidCallback onToggle;

  static const String _passwordSvg =
      '''<svg xmlns="http://www.w3.org/2000/svg" width="200" height="200" viewBox="0 0 24 24"><path fill="#979797" d="m10.758 11.828l7.849-7.849l1.414 1.414l-1.414 1.414l2.474 2.475l-1.414 1.415l-2.475-2.475l-1.414 1.414l2.121 2.121l-1.414 1.414l-2.121-2.12l-2.192 2.191a5.002 5.002 0 0 1-7.708 6.293a5 5 0 0 1 6.294-7.707Zm-.637 6.293A3 3 0 1 0 5.88 13.88a3 3 0 0 0 4.242 4.242Z"/></svg>''';

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: data.sy(63).clamp(56.0, 63.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: const Color(0xFF1F1F39),
              fontWeight: FontWeight.w600,
              fontSize: data.sy(12).clamp(10.0, 12.0),
              height: 16 / 12,
            ),
          ),
          SizedBox(height: data.sy(8)),
          Row(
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
                  style: TextStyle(
                    color: const Color(0xFF646464),
                    fontWeight: FontWeight.w400,
                    fontSize: data.sy(14).clamp(12.0, 14.0),
                    height: 24 / 14,
                  ),
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: hint,
                    hintStyle: TextStyle(
                      color: const Color(0xFF646464),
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
              GestureDetector(
                onTap: onToggle,
                child: Icon(
                  obscureText
                      ? Icons.remove_red_eye_outlined
                      : Icons.visibility_off_outlined,
                  color: const Color(0xFFA2A8B7),
                  size: data.sy(20).clamp(16.0, 20.0),
                ),
              ),
            ],
          ),
          const Spacer(),
          const Divider(height: 1, thickness: 1, color: Color(0xFFD7D7D7)),
        ],
      ),
    );
  }
}
