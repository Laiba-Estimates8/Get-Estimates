import 'package:app/app/router/app_router.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/presentation/widgets/home_owner_bottom_nav.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:flutter/material.dart';

class HomeOwnerHelpPage extends StatefulWidget {
  const HomeOwnerHelpPage({super.key});

  @override
  State<HomeOwnerHelpPage> createState() => _HomeOwnerHelpPageState();
}

class _HomeOwnerHelpPageState extends State<HomeOwnerHelpPage> {
  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  int _expandedIndex = 1;

  static const List<_FaqItem> _faqItems = [
    _FaqItem('How does TaskRabbit work?'),
    _FaqItem(
      'What factors affect the price?',
      answer: 'Our taskers use a timer to track their time on the job.',
    ),
    _FaqItem('What if something goes wrong?'),
    _FaqItem('How do I leave feedback?'),
    _FaqItem('How do I download my bill?'),
    _FaqItem('How to choose a different tasker?'),
  ];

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
                  data.homeOwnerShellNavOverlayHeight(context),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildTopBar(context, data),
                    SizedBox(height: data.sy(28)),
                    InkWell(
                      onTap: () => Navigator.of(
                        context,
                      ).pushNamed(AppRouter.homeOwnerLiveChat),
                      borderRadius: BorderRadius.circular(data.sr(14)),
                      child: Container(
                        width: double.infinity,
                        height: data.sy(50).clamp(46.0, 52.0),
                        decoration: BoxDecoration(
                          color: Colors.white,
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
                              color: Color.fromRGBO(255, 255, 255, 0.85),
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
                                          color: Colors.black,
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
                                      color: Colors.black,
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
                                        color: Colors.black,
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
    return SizedBox(
      height: data.sy(32).clamp(30.0, 36.0),
      child: Row(
        children: [
          InkWell(
            onTap: () => Navigator.of(context).maybePop(),
            borderRadius: BorderRadius.circular(data.sr(10)),
            child: Container(
              width: data.sr(27).clamp(24.0, 27.0),
              height: data.sr(27).clamp(24.0, 27.0),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.white),
                borderRadius: BorderRadius.circular(data.sr(10)),
              ),
              child: Icon(
                Icons.arrow_back_ios_new_rounded,
                size: data.sr(13).clamp(11.0, 13.0),
                color: Colors.white,
              ),
            ),
          ),
          SizedBox(width: data.sx(12)),
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Text(
                  'Help',
                  maxLines: 1,
                  softWrap: false,
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: data.sp(28).clamp(22.0, 28.0),
                    height: 24 / 28,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FaqItem {
  const _FaqItem(this.title, {this.answer});

  final String title;
  final String? answer;
}
