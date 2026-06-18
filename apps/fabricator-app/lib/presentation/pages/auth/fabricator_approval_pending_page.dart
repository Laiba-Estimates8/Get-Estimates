import 'package:app/app/router/app_router.dart';
import 'package:app/core/auth/sign_up_flow.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:flutter/material.dart';

class FabricatorApprovalPendingPage extends StatelessWidget {
  const FabricatorApprovalPendingPage({super.key});

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  @override
  Widget build(BuildContext context) {
    return ResponsivePage(
      designWidth: _designWidth,
      designHeight: _designHeight,
      backgroundColor: const Color(0xFFF4F7F5),
      statusBarForegroundColor: Colors.black,
      builder: (context, data) {
        return Center(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: data.sx(28)),
            child: Container(
              width: double.infinity,
              padding: EdgeInsets.fromLTRB(
                data.sx(24),
                data.sy(28),
                data.sx(24),
                data.sy(22),
              ),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(data.sr(22)),
                border: Border.all(color: AppColors.borderFor(context)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: data.sr(58),
                    height: data.sr(58),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: const Color(0xFFD6DADF),
                        width: 2,
                      ),
                    ),
                    child: Icon(
                      Icons.schedule_rounded,
                      size: data.sr(30),
                      color: const Color(0xFF9AA1AA),
                    ),
                  ),
                  SizedBox(height: data.sy(16)),
                  Text(
                    'Waiting For Admin Confirmation',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: const Color(0xFF4A5565),
                      fontSize: data.sp(20).clamp(18.0, 20.0),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  SizedBox(height: data.sy(10)),
                  Text(
                    'Your request has been received and is currently waiting for admin confirmation. Please check back later or wait for a notification once it\'s approved.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: const Color(0xFF6A7282),
                      fontSize: data.sp(12).clamp(11.0, 12.0),
                      fontWeight: FontWeight.w400,
                      height: 1.45,
                    ),
                  ),
                  SizedBox(height: data.sy(18)),
                  SizedBox(
                    width: double.infinity,
                    height: data.sy(46).clamp(42.0, 48.0),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: AppColors.primaryGrGradient,
                        borderRadius: BorderRadius.circular(data.sr(12)),
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(data.sr(12)),
                          onTap: () {
                            Navigator.of(context).pushNamedAndRemoveUntil(
                              AppRouter.loginSignupSixSignIn,
                              (_) => false,
                            );
                          },
                          child: Center(
                            child: Text(
                              'Back to Sign In',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                                fontSize: data.sp(14).clamp(13.0, 14.0),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: data.sy(10)),
                  TextButton(
                    onPressed: () {
                      SignUpFlow.instance.markFabricatorApproved();
                      Navigator.of(context).pushNamedAndRemoveUntil(
                        AppRouter.loginSignupSixSignIn,
                        (_) => false,
                      );
                    },
                    child: const Text('Demo: Mark Approved'),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
