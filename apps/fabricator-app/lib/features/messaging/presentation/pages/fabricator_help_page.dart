import 'package:go_router/go_router.dart';
import 'package:app/core/router/app_router.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/auth/domain/entities/fabricator_auth_intent.dart';
import 'package:app/features/auth/presentation/widgets/fabricator_auth_gate.dart';
import 'package:app/features/shell/presentation/widgets/fabricator_back_title_header_row.dart';
import 'package:app/features/shell/presentation/widgets/fabricator_bottom_nav.dart';
import 'package:app/shared/widgets/responsive_page.dart';
import 'package:flutter/material.dart';

class FabricatorHelpPage extends StatefulWidget {
  const FabricatorHelpPage({super.key});

  @override
  State<FabricatorHelpPage> createState() => _FabricatorHelpPageState();
}

class _FabricatorHelpPageState extends State<FabricatorHelpPage> {
  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  int _expandedIndex = -1;

  static const List<_FaqItem> _faqItems = [
    _FaqItem(
      'What is Get Estimates?',
      answer:
          'Get Estimates is a home construction app that gives instant cost estimates for windows, ceilings, gates, wardrobe panels, railings, and more — while connecting you with verified local vendors.',
    ),
    _FaqItem(
      'Is Get Estimates free for homeowners?',
      answer:
          'Yes, completely free. You can create estimates, explore designs, save projects, and receive vendor bids without any charges.',
    ),
    _FaqItem(
      'Which categories support instant estimates?',
      answer:
          'You can get instant estimates for:\n\n'
          '• Windows\n'
          '• Main Gates\n'
          '• Railings & Grills\n'
          '• Wardrobe Aluminum Panels\n'
          '• Ceilings',
    ),
    _FaqItem(
      'Why do some categories not show estimates?',
      answer:
          'Some sections are for inspiration only. You can explore and save designs, but estimates are not available for categories like entrance doors, kitchen wardrobes, furniture, and room designs.',
    ),
    _FaqItem(
      'Are app estimates final prices?',
      answer:
          'No. Estimates are market-based approximations. Final pricing depends on site conditions and the vendor\'s official quotation.',
    ),
    _FaqItem(
      'How can I hire a vendor?',
      answer:
          'After creating an estimate, post it to the marketplace. Verified vendors will send bids, and you can compare prices, ratings, and previous work before hiring.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ResponsivePage(
      designWidth: _designWidth,
      designHeight: _designHeight,
      statusBarForegroundColor: Colors.white,
      decoration: BoxDecoration(
        gradient: isDark
            ? const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF0F1914), Color(0xFF1B5A40)],
              )
            : const LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [Color(0xFF4C8F70), Color(0xFF3A7057)],
              ),
      ),
      builder: (context, data) {
        return Stack(
          fit: StackFit.expand,
          children: [
            Positioned(
              top: data.sy(-8),
              left: 0,
              child: Container(
                width: data.width,
                height: data.sy(445),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: [0.1105, 1],
                    colors: [
                      Color.fromRGBO(0, 0, 0, 0.5),
                      Color.fromRGBO(0, 0, 0, 0),
                    ],
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  data.sx(16),
                  data.sy(59),
                  data.sx(16),
                  data.fabricatorBottomNavOuterHeight + data.sy(28),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildTopBar(context, data),
                    SizedBox(height: data.sy(28)),
                    InkWell(
                      onTap: () async {
                        final extra = <String, dynamic>{
                          AppRouter.fabricatorPopRouteKey:
                              AppRouter.fabricatorHelp,
                        };
                        final result = await FabricatorAuthGate.requireAuth(
                          context,
                          intent: FabricatorAuthIntent(
                            routeName: AppRouter.fabricatorLiveChat,
                            routeArguments: extra,
                          ),
                          title: 'Log in to chat with support',
                          message:
                              'Enter your phone number to start a support chat with Get Estimates.',
                        );
                        if (!context.mounted ||
                            result !=
                                FabricatorAuthRequirementResult.granted) {
                          return;
                        }
                        context.pushNamed(
                          AppRouter.fabricatorLiveChat,
                          extra: extra,
                        );
                      },
                      borderRadius: BorderRadius.circular(data.sr(14)),
                      child: Container(
                        width: double.infinity,
                        height: data.sy(50).clamp(46.0, 52.0),
                        decoration: BoxDecoration(
                          color: isDark ? AppColors.darkSurface : Colors.white,
                          borderRadius: BorderRadius.circular(data.sr(14)),
                        ),
                        child: Center(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.headset_mic_outlined,
                                color: AppColors.primaryGrStart,
                                size: data.sr(16),
                              ),
                              SizedBox(width: data.sx(8)),
                              Text(
                                'Live chat',
                                style: TextStyle(
                                  color: AppColors.primaryGrStart,
                                  fontWeight: FontWeight.w600,
                                  fontSize: data.sp(14).clamp(12.0, 14.0),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    SizedBox(height: data.sy(28)),
                    Text(
                      'Common questions',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: data.sp(14).clamp(12.0, 14.0),
                      ),
                    ),
                    SizedBox(height: data.sy(10)),
                    ...List.generate(_faqItems.length, (index) {
                      final item = _faqItems[index];
                      final isExpanded = _expandedIndex == index;
                      return Padding(
                        padding: EdgeInsets.only(bottom: data.sy(10)),
                        child: InkWell(
                          onTap: () {
                            setState(() {
                              _expandedIndex = isExpanded ? -1 : index;
                            });
                          },
                          borderRadius: BorderRadius.circular(data.sr(14)),
                          child: Container(
                            width: double.infinity,
                            padding: EdgeInsets.fromLTRB(
                              data.sx(22),
                              data.sy(15),
                              data.sx(18),
                              isExpanded ? data.sy(16) : data.sy(15),
                            ),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? AppColors.darkSurface
                                  : const Color.fromRGBO(255, 255, 255, 0.85),
                              borderRadius: BorderRadius.circular(data.sr(14)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        item.title,
                                        style: TextStyle(
                                          color: isDark
                                              ? AppColors.darkText
                                              : Colors.black,
                                          fontWeight: FontWeight.w600,
                                          fontSize: data
                                              .sp(14)
                                              .clamp(12.0, 14.0),
                                        ),
                                      ),
                                    ),
                                    Icon(
                                      isExpanded
                                          ? Icons.keyboard_arrow_up_rounded
                                          : Icons.keyboard_arrow_down_rounded,
                                      color: isDark
                                          ? AppColors.darkText
                                          : Colors.black,
                                      size: data.sr(22),
                                    ),
                                  ],
                                ),
                                if (isExpanded && item.answer != null) ...[
                                  SizedBox(height: data.sy(10)),
                                  Padding(
                                    padding: EdgeInsets.only(
                                      right: data.sx(12),
                                    ),
                                    child: Text(
                                      item.answer!,
                                      style: TextStyle(
                                        color: isDark
                                            ? AppColors.darkMutedText
                                            : Colors.black,
                                        fontWeight: FontWeight.w400,
                                        fontSize: data.sp(14).clamp(12.0, 14.0),
                                        height: 1.6,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: FabricatorBottomNav(
                data: data,
                activeTab: FabricatorNavTab.profile,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildTopBar(BuildContext context, ResponsivePageData data) {
    return FabricatorBackTitleHeaderRow(
      data: data,
      title: 'Help',
      foregroundColor: Colors.white,
      onBack: () {
        final args = ModalRoute.of(context)?.settings.arguments;
        String? popRoute;
        if (args is Map) {
          final route = args[AppRouter.fabricatorPopRouteKey];
          if (route is String && route.isNotEmpty) {
            popRoute = route;
          }
        }
        final nav = Navigator.of(context);
        if (nav.canPop()) {
          nav.pop();
          return;
        }
        context.goNamed(popRoute ?? AppRouter.fabricatorProfile);
      },
    );
  }
}

class _FaqItem {
  const _FaqItem(this.title, {this.answer});

  final String title;
  final String? answer;
}



