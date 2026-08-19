import 'package:go_router/go_router.dart';
import 'dart:math' as math;

import 'package:app/core/di/injector.dart';
import 'package:app/core/router/app_router.dart';
import 'package:app/core/storage/local_storage_service.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/shared/widgets/responsive_page.dart';
import 'package:app/features/auth/domain/usecases/load_auth_sign_up_draft_usecase.dart';
import 'package:app/features/auth/domain/usecases/save_auth_sign_up_draft_usecase.dart';
import 'package:app/features/auth/domain/entities/auth_sign_up_draft.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class LoginSignupPageOne extends StatelessWidget {
  const LoginSignupPageOne({super.key});

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;
  static const _googleSvg = '''
<svg width="200" height="200" xmlns="http://www.w3.org/2000/svg" viewBox="0 0 16 16"><g fill="none" fill-rule="evenodd" clip-rule="evenodd"><path fill="#F44336" d="M7.209 1.061c.725-.081 1.154-.081 1.933 0a6.57 6.57 0 0 1 3.65 1.82a100 100 0 0 0-1.986 1.93q-1.876-1.59-4.188-.734q-1.696.78-2.362 2.528a78 78 0 0 1-2.148-1.658a.26.26 0 0 0-.16-.027q1.683-3.245 5.26-3.86" opacity=".987"/><path fill="#FFC107" d="M1.946 4.92q.085-.013.161.027a78 78 0 0 0 2.148 1.658A7.6 7.6 0 0 0 4.04 7.99q.037.678.215 1.331L2 11.116Q.527 8.038 1.946 4.92" opacity=".997"/><path fill="#448AFF" d="M12.685 13.29a26 26 0 0 0-2.202-1.74q1.15-.812 1.396-2.228H8.122V6.713q3.25-.027 6.497.055q.616 3.345-1.423 6.032a7 7 0 0 1-.51.49" opacity=".999"/><path fill="#43A047" d="M4.255 9.322q1.23 3.057 4.51 2.854a3.94 3.94 0 0 0 1.718-.626q1.148.812 2.202 1.74a6.62 6.62 0 0 1-4.027 1.684a6.4 6.4 0 0 1-1.02 0Q3.82 14.524 2 11.116z" opacity=".993"/></g></svg>
''';
  static const _facebookSvg = '''
<svg xmlns="http://www.w3.org/2000/svg" width="200" height="200" viewBox="0 0 256 256"><path fill="#1877F2" d="M256 128C256 57.308 198.692 0 128 0C57.308 0 0 57.307 0 128c0 63.888 46.808 116.843 108 126.445V165H75.5v-37H108V99.8c0-32.08 19.11-49.8 48.347-49.8C170.352 50 185 52.5 185 52.5V84h-16.14C152.958 84 148 93.867 148 103.99V128h35.5l-5.675 37H148v89.445c61.192-9.602 108-62.556 108-126.445"/><path fill="#FFF" d="m177.825 165l5.675-37H148v-24.01C148 93.866 152.959 84 168.86 84H185V52.5S170.352 50 156.347 50C127.11 50 108 67.72 108 99.8V128H75.5v37H108v89.445A128.959 128.959 0 0 0 128 256a128.9 128.9 0 0 0 20-1.555V165h29.825"/></svg>
''';
  static const _appleSvg = '''
<svg xmlns="http://www.w3.org/2000/svg" width="200" height="200" viewBox="0 0 24 24"><path fill="#000000" d="M19.741 8.819c-.117.09-2.198 1.244-2.198 3.81c0 2.968 2.647 4.019 2.727 4.045c-.013.064-.421 1.438-1.396 2.838c-.87 1.232-1.778 2.462-3.159 2.462s-1.737-.79-3.332-.79c-1.554 0-2.106.816-3.37.816c-1.263 0-2.145-1.14-3.159-2.54c-1.174-1.644-2.123-4.199-2.123-6.623c0-3.888 2.568-5.95 5.095-5.95c1.343 0 2.462.868 3.306.868c.802 0 2.053-.92 3.58-.92c.58 0 2.66.051 4.03 1.984m-4.753-3.63c.632-.739 1.078-1.763 1.078-2.787A2 2 0 0 0 16.029 2c-1.028.038-2.251.674-2.988 1.516c-.58.648-1.12 1.672-1.12 2.71c0 .156.027.312.039.362c.065.012.17.026.276.026c.922 0 2.082-.608 2.753-1.426"/></svg>
''';

  Future<void> _prepareSelectedRoleDraft() async {
    final currentDraft = getIt<LoadAuthSignUpDraftUseCase>()();
    final selectedRole = LocalStorageService.instance.selectedAuthRole;
    final role = selectedRole == AuthUserRole.architect.name
        ? AuthUserRole.architect
        : AuthUserRole.fabricator;
    await getIt<SaveAuthSignUpDraftUseCase>()(
      currentDraft.copyWith(role: role),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ResponsivePage(
      designWidth: _designWidth,
      designHeight: _designHeight,
      statusBarForegroundColor: Colors.white,
      builder: (context, data) {
        final isDark = AppColors.isDark(context);
        final cardColor = isDark
            ? AppColors.darkSurfaceElevated.withValues(alpha: 0.96)
            : const Color(0xFFF0F5F3);
        final cardBorder = AppColors.borderFor(context);
        final titleColor = AppColors.textFor(context);
        final secondaryColor = AppColors.mutedFor(context);
        final secondaryButtonFill = isDark
            ? AppColors.darkSurface
            : const Color(0xFFF7F7F7);
        final cardHeight = data.sy(390).clamp(280.0, 410.0);
        final minTop = data.sy(290);
        final maxTop = math.max(
          minTop,
          data.height - data.topOffset - data.bottomOffset - cardHeight,
        );
        final cardTop = data.sy(429).clamp(minTop, maxTop);

        return Stack(
          children: [
            Positioned.fill(
              child: Image.asset(
                'assets/images/ls_page_1_bg.png',
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Image.asset(
                    'assets/images/ls_page_4_bg.png',
                    fit: BoxFit.cover,
                  );
                },
              ),
            ),
            Positioned.fill(
              child: Image.asset(
                'assets/images/ls_page_1_overlay.png',
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Container(color: Colors.black.withValues(alpha: 0.28));
                },
              ),
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: const [0.5558, 0.747],
                      colors: [
                        Colors.white.withValues(alpha: 0),
                        Colors.black.withValues(alpha: 1),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: cardTop,
              left: data.sx(16),
              child: Container(
                width: data.sx(343),
                height: cardHeight,
                padding: EdgeInsets.fromLTRB(
                  data.sx(16),
                  data.sy(16),
                  data.sx(16),
                  data.sy(20),
                ),
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(data.sy(16)),
                  border: Border.all(color: cardBorder, width: 1),
                  boxShadow: [
                    BoxShadow(
                      color: isDark
                          ? const Color(0x22000000)
                          : const Color(0x0D000000),
                      blurRadius: 10,
                      offset: Offset(0, 1),
                    ),
                  ],
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return SingleChildScrollView(
                      physics: const ClampingScrollPhysics(),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: constraints.maxHeight,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              "Let's get started!",
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: data.sy(30).clamp(18.0, 30.0),
                                height: 1.15,
                                color: titleColor,
                              ),
                            ),
                            SizedBox(height: data.sy(4).clamp(2.0, 6.0)),
                            Text(
                              'Select to login with your account or create one',
                              style: TextStyle(
                                fontWeight: FontWeight.w400,
                                fontSize: data.sy(14).clamp(11.0, 16.0),
                                color: secondaryColor,
                              ),
                            ),
                            SizedBox(height: data.sy(12).clamp(8.0, 16.0)),
                            SizedBox(
                              height: data.sy(50).clamp(44.0, 50.0),
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    begin: Alignment.centerLeft,
                                    end: Alignment.centerRight,
                                    colors: [
                                      Color(0xFF4C8F70),
                                      Color(0xFF3A7057),
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(
                                    data.sy(25),
                                  ),
                                ),
                                child: Material(
                                  color: Colors.transparent,
                                  child: InkWell(
                                    onTap: () {
                                      _prepareSelectedRoleDraft().then((_) {
                                        if (!context.mounted) return;
                                        context.goNamed(
                                          AppRouter.loginSignupFourPhoneNumber,
                                          extra: const {'flow': 'phone-signup'},
                                        );
                                      });
                                    },
                                    borderRadius: BorderRadius.circular(
                                      data.sy(25),
                                    ),
                                    child: Center(
                                      child: Text(
                                        'Sign Up',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w500,
                                          fontSize: data
                                              .sy(16)
                                              .clamp(14.0, 18.0),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            SizedBox(height: data.sy(10).clamp(8.0, 12.0)),
                            SizedBox(
                              height: data.sy(50).clamp(44.0, 50.0),
                              child: OutlinedButton(
                                onPressed: () {
                                  context.goNamed(
                                    AppRouter.loginSignupSixSignIn,
                                  );
                                },
                                style: OutlinedButton.styleFrom(
                                  backgroundColor: secondaryButtonFill,
                                  side: BorderSide(color: cardBorder),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(
                                      data.sy(25),
                                    ),
                                  ),
                                ),
                                child: Text(
                                  'Sign In',
                                  style: TextStyle(
                                    color: titleColor,
                                    fontWeight: FontWeight.w500,
                                    fontSize: data.sy(16).clamp(14.0, 18.0),
                                  ),
                                ),
                              ),
                            ),
                            SizedBox(height: data.sy(10).clamp(8.0, 14.0)),
                            Center(
                              child: Text(
                                'Or continue with',
                                style: TextStyle(
                                  fontWeight: FontWeight.w400,
                                  fontSize: data.sy(14).clamp(10.0, 14.0),
                                  color: secondaryColor,
                                ),
                              ),
                            ),
                            SizedBox(height: data.sy(10).clamp(8.0, 12.0)),
                            Row(
                              children: [
                                _SocialButton(
                                  icon: SvgPicture.string(
                                    _googleSvg,
                                    width: 18,
                                    height: 18,
                                  ),
                                  data: data,
                                ),
                                SizedBox(width: data.sx(10)),
                                _SocialButton(
                                  icon: SvgPicture.string(
                                    _facebookSvg,
                                    width: 18,
                                    height: 18,
                                  ),
                                  data: data,
                                ),
                                SizedBox(width: data.sx(10)),
                                _SocialButton(
                                  icon: SvgPicture.string(
                                    _appleSvg,
                                    width: 18,
                                    height: 18,
                                  ),
                                  data: data,
                                ),
                              ],
                            ),
                            SizedBox(height: data.sy(8).clamp(6.0, 10.0)),
                            Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: data.sx(4),
                              ),
                              child: Text.rich(
                                TextSpan(
                                  style: TextStyle(
                                    color: secondaryColor,
                                    fontWeight: FontWeight.w400,
                                    fontSize: data.sy(12).clamp(9.5, 12.5),
                                    height: 1.25,
                                  ),
                                  children: [
                                    const TextSpan(
                                      text:
                                          'By tapping continue with Apple, Facebook, Google, you agree with our ',
                                    ),
                                    TextSpan(
                                      text: 'Terms Conditions',
                                      style: TextStyle(
                                        color: titleColor,
                                        decoration: TextDecoration.underline,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    const TextSpan(text: ' and '),
                                    TextSpan(
                                      text: 'Privacy Policy',
                                      style: TextStyle(
                                        color: titleColor,
                                        decoration: TextDecoration.underline,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                                textAlign: TextAlign.center,
                                softWrap: true,
                              ),
                            ),
                            SizedBox(height: data.sy(10).clamp(8.0, 14.0)),
                          ],
                        ),
                      ),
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

class _SocialButton extends StatelessWidget {
  const _SocialButton({required this.icon, required this.data});

  final Widget icon;
  final ResponsivePageData data;

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    return Expanded(
      child: SizedBox(
        height: data.sy(40),
        child: OutlinedButton(
          onPressed: () {},
          style: OutlinedButton.styleFrom(
            backgroundColor: isDark
                ? AppColors.darkSurface
                : const Color(0xFFF7F7F7),
            side: BorderSide(color: AppColors.borderFor(context)),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(data.sy(20)),
            ),
            padding: EdgeInsets.zero,
          ),
          child: icon,
        ),
      ),
    );
  }
}
