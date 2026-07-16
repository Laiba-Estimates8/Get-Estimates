import 'package:app/app/router/app_router.dart';
import 'package:app/shared/models/homeowner_auth_access.dart';
import 'package:app/features/auth/presentation/navigation/homeowner_auth_gate.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/shared/widgets/home_owner_back_title_header_row.dart';
import 'package:app/features/shell/presentation/widgets/home_owner_bottom_nav.dart';
import 'package:app/shared/presentation/responsive_page.dart';
import 'package:flutter/material.dart';

class HomeOwnerHelpPage extends StatefulWidget {
  const HomeOwnerHelpPage({super.key});

  @override
  State<HomeOwnerHelpPage> createState() => _HomeOwnerHelpPageState();
}

class _HomeOwnerHelpPageState extends State<HomeOwnerHelpPage> {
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
          '• Entrance Doors\n'
          '• Room Doors\n'
          '• Railings\n'
          '• Safety Grills\n'
          '• Wardrobe Panels\n'
          '• Ceilings',
    ),
    _FaqItem(
      'Why do some categories not show estimates?',
      answer:
          'Some sections are for inspiration only. You can explore and save designs, but estimates are not available for categories like kitchen cabinets, furniture, and room designs.',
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
        final contentWidth = (data.width * 0.9).clamp(320.0, 760.0);
        final horizontalInset = ((data.width - contentWidth) / 2).clamp(
          16.0,
          72.0,
        );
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
                  horizontalInset,
                  data.sy(59),
                  horizontalInset,
                  data.homeOwnerShellNavOverlayHeight(context),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildTopBar(context, data),
                    SizedBox(height: data.sy(28)),
                    Row(
                      children: [
                        Expanded(
                          child: InkWell(
                            onTap: () => AppRouter.push(
                              context,
                              AppRouter.homeOwnerAiChat,
                            ),
                            borderRadius: BorderRadius.circular(data.sr(14)),
                            child: Container(
                              height: data.sy(50).clamp(46.0, 52.0),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? AppColors.darkSurface
                                    : Colors.white,
                                borderRadius: BorderRadius.circular(
                                  data.sr(14),
                                ),
                              ),
                              child: Center(
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.smart_toy_outlined,
                                      color: AppColors.primaryGrStart,
                                      size: data.sr(16),
                                    ),
                                    SizedBox(width: data.sx(6)),
                                    Flexible(
                                      child: Text(
                                        'AI assistant',
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: AppColors.primaryGrStart,
                                          fontWeight: FontWeight.w600,
                                          fontSize: data
                                              .sp(13)
                                              .clamp(11.0, 13.0),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        SizedBox(width: data.sx(10)),
                        Expanded(
                          child: InkWell(
                            onTap: () async {
                              if (!HomeownerAuthGate.isAuthenticated) {
                                await HomeownerAuthGate.requireAuth(
                                  context,
                                  intent: const HomeownerAuthIntent(
                                    routeName: AppRouter.homeOwnerLiveChat,
                                    fallbackRouteName: AppRouter.homeOwnerHelp,
                                  ),
                                  message:
                                      'Enter your phone number to chat with live support.',
                                );
                                return;
                              }
                              if (!context.mounted) return;
                              AppRouter.push(
                                context,
                                AppRouter.homeOwnerLiveChat,
                              );
                            },
                            borderRadius: BorderRadius.circular(data.sr(14)),
                            child: Container(
                              height: data.sy(50).clamp(46.0, 52.0),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? AppColors.darkSurface
                                    : Colors.white,
                                borderRadius: BorderRadius.circular(
                                  data.sr(14),
                                ),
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
                                    SizedBox(width: data.sx(6)),
                                    Flexible(
                                      child: Text(
                                        'Live support chat',
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: AppColors.primaryGrStart,
                                          fontWeight: FontWeight.w600,
                                          fontSize: data
                                              .sp(13)
                                              .clamp(11.0, 13.0),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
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
              child: HomeOwnerBottomNav(
                data: data,
                activeTab: HomeOwnerNavTab.profile,
                useViewPaddingBottomInset: true,
                onTabSelected: (i) =>
                    HomeOwnerBottomNav.navigateToDashboardTab(context, i),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildTopBar(BuildContext context, ResponsivePageData data) {
    return HomeOwnerBackTitleHeaderRow(
      data: data,
      title: 'Help',
      foregroundColor: Colors.white,
      onBack: () => Navigator.of(context).maybePop(),
    );
  }
}

class _FaqItem {
  const _FaqItem(this.title, {this.answer});

  final String title;
  final String? answer;
}
