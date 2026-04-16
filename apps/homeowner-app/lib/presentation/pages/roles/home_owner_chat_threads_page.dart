import 'package:app/app/router/app_router.dart';
import 'package:app/core/home_owner/homeowner_messaging_center.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/presentation/widgets/home_owner_bottom_nav.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

/// Messages hub: support, fabricator quote chats, and project updates shortcut.
class HomeOwnerChatThreadsPage extends StatefulWidget {
  const HomeOwnerChatThreadsPage({super.key});

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  @override
  State<HomeOwnerChatThreadsPage> createState() =>
      _HomeOwnerChatThreadsPageState();
}

class _HomeOwnerChatThreadsPageState extends State<HomeOwnerChatThreadsPage> {
  @override
  void initState() {
    super.initState();
    HomeownerMessagingCenter.instance.ensureStarted();
    HomeownerMessagingCenter.instance.addListener(_onCenter);
  }

  @override
  void dispose() {
    HomeownerMessagingCenter.instance.removeListener(_onCenter);
    super.dispose();
  }

  void _onCenter() {
    if (mounted) setState(() {});
  }

  Widget _buildTopBar(BuildContext context, ResponsivePageData data) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: () {
            if (Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
              return;
            }
            Navigator.of(context).pushReplacementNamed(
              AppRouter.homeOwnerInterface,
            );
          },
          borderRadius: BorderRadius.circular(data.sr(10)),
          child: Container(
            width: data.sr(27).clamp(24.0, 27.0),
            height: data.sr(27).clamp(24.0, 27.0),
            decoration: BoxDecoration(
              border: Border.all(color: const Color(0xFF1F1F39)),
              borderRadius: BorderRadius.circular(data.sr(10)),
            ),
            child: Icon(
              Icons.arrow_back_ios_new_rounded,
              size: data.sr(13).clamp(11.0, 13.0),
              color: const Color(0xFF1F1F39),
            ),
          ),
        ),
        SizedBox(width: data.sx(12)),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Text(
                  'Messages',
                  maxLines: 1,
                  softWrap: false,
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: data.sp(28).clamp(22.0, 28.0),
                    height: 24 / 28,
                    color: const Color(0xFF0A0A0A),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _threadTile({
    required ResponsivePageData data,
    required IconData icon,
    required String title,
    required String preview,
    required String timeLabel,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(data.sr(14)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(data.sr(14)),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: data.sx(14),
            vertical: data.sy(14).clamp(12.0, 16.0),
          ),
          child: Row(
            children: [
              Container(
                width: data.sr(48).clamp(44.0, 52.0),
                height: data.sr(48).clamp(44.0, 52.0),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0F5F3),
                  borderRadius: BorderRadius.circular(data.sr(12)),
                ),
                child: Icon(
                  icon,
                  color: AppColors.primaryGrStart,
                  size: data.sr(24),
                ),
              ),
              SizedBox(width: data.sx(12)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: data.sp(14).clamp(13.0, 14.0),
                              color: const Color(0xFF1F2937),
                            ),
                          ),
                        ),
                        if (timeLabel.isNotEmpty)
                          Text(
                            timeLabel,
                            style: TextStyle(
                              fontWeight: FontWeight.w400,
                              fontSize: data.sp(11).clamp(10.0, 11.0),
                              color: const Color(0xFF9CA3AF),
                            ),
                          ),
                      ],
                    ),
                    SizedBox(height: data.sy(4)),
                    Text(
                      preview,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w400,
                        fontSize: data.sp(12).clamp(11.0, 12.0),
                        height: 1.35,
                        color: const Color(0xFF6B7280),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final canPop = Navigator.of(context).canPop();
    final center = HomeownerMessagingCenter.instance;
    final uid = FirebaseAuth.instance.currentUser?.uid;

    return PopScope(
      canPop: canPop,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          Navigator.of(context).pushReplacementNamed(
            AppRouter.homeOwnerInterface,
          );
        }
      },
      child: ResponsivePage(
        designWidth: HomeOwnerChatThreadsPage._designWidth,
        designHeight: HomeOwnerChatThreadsPage._designHeight,
        backgroundColor: const Color(0xFFF0F5F3),
        statusBarForegroundColor: Colors.black,
        builder: (context, data) {
          final topRadius = data.sr(24);
          final support = center.supportPreview;
          final fabricators = center.fabricatorThreads;

          final children = <Widget>[];

          if (uid == null) {
            children.add(
              Padding(
                padding: EdgeInsets.all(data.sx(24)),
                child: Text(
                  'Sign in to view your messages.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: const Color(0xFF6B7280),
                    fontSize: data.sp(14).clamp(12.0, 14.0),
                  ),
                ),
              ),
            );
          } else {
            children.add(
              _threadTile(
                data: data,
                icon: Icons.support_agent_rounded,
                title: 'Support',
                preview: support?.preview ??
                    'Hello! How can we help you today?',
                timeLabel: formatMessageThreadTime(support?.lastAt),
                onTap: () {
                  Navigator.of(context).pushNamed(
                    AppRouter.homeOwnerLiveChat,
                    arguments: const {'mode': 'support'},
                  );
                },
              ),
            );
            for (final row in fabricators) {
              children.add(
                _threadTile(
                  data: data,
                  icon: Icons.handyman_outlined,
                  title: row.peerName,
                  preview: '${row.projectLabel} · ${row.preview}',
                  timeLabel: formatMessageThreadTime(row.lastAt),
                  onTap: () {
                    Navigator.of(context).pushNamed(
                      AppRouter.homeOwnerBidVendorChat,
                      arguments: {
                        'bidProjectId': row.bidProjectId,
                        'vendorId': row.vendorId,
                        'peerTitle': row.peerName,
                      },
                    );
                  },
                ),
              );
            }
            children.add(
              _threadTile(
                data: data,
                icon: Icons.folder_open_rounded,
                title: 'Project updates',
                preview:
                    'Bids, quotes, and marketplace activity appear in Notifications.',
                timeLabel: '',
                onTap: () {
                  Navigator.of(context)
                      .pushNamed(AppRouter.homeOwnerNotification);
                },
              ),
            );
          }

          return Stack(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      data.sx(16),
                      data.sy(59),
                      data.sx(16),
                      0,
                    ),
                    child: _buildTopBar(context, data),
                  ),
                  SizedBox(height: data.sy(20)),
                  Expanded(
                    child: Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(topRadius),
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: ListView.separated(
                        physics: const ClampingScrollPhysics(),
                        padding: EdgeInsets.fromLTRB(
                          data.sx(16),
                          data.sy(16),
                          data.sx(16),
                          data.homeOwnerShellNavOverlayHeight(context),
                        ),
                        itemCount: children.length,
                        separatorBuilder: (context, index) => SizedBox(
                          height: data.sy(10).clamp(8.0, 12.0),
                        ),
                        itemBuilder: (context, index) => children[index],
                      ),
                    ),
                  ),
                ],
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: HomeOwnerBottomNav(
                  data: data,
                  activeTab: HomeOwnerNavTab.home,
                  disableActiveState: true,
                  useViewPaddingBottomInset: true,
                  onTabSelected: (i) =>
                      HomeOwnerBottomNav.navigateToDashboardTab(context, i),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
