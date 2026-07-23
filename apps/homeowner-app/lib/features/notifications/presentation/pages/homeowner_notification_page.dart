import 'dart:async';

import 'package:app/app/router/app_router.dart';
import 'package:app/core/services/notification_service.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/auth/application/use_cases/homeowner_auth_session_use_case.dart';
import 'package:app/features/notifications/data/repositories/homeowner_notifications_repository.dart';
import 'package:app/features/notifications/domain/entities/homeowner_notification_item.dart';
import 'package:app/features/notifications/domain/entities/homeowner_notification_payload.dart';
import 'package:app/features/notifications/presentation/cubit/homeowner_notifications_cubit.dart';
import 'package:app/app/notifications/homeowner_notification_navigation.dart';
import 'package:app/features/shell/presentation/widgets/home_owner_bottom_nav.dart';
import 'package:app/shared/widgets/home_owner_mint_sheet_layout.dart';
import 'package:app/shared/presentation/responsive_page.dart';
import 'package:app/shared/widgets/home_owner_back_title_header_row.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';

class HomeownerNotificationPage extends StatelessWidget {
  const HomeownerNotificationPage({super.key});

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;
  static const _newBidIconSvg = 'assets/images/notification_new_bid.svg';

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final userId = HomeownerAuthSessionUseCase.instance.authenticatedUser?.uid;

    return BlocProvider(
      create: (_) {
        final cubit = HomeownerNotificationsCubit(
          HomeownerNotificationsRepository(),
        );
        if (userId != null && userId.isNotEmpty) {
          cubit.load(userId);
        }
        return cubit;
      },
      child: _NotificationPermissionGate(
        requestPermission: userId != null && userId.isNotEmpty,
        child: ResponsivePage(
          designWidth: _designWidth,
          designHeight: _designHeight,
          backgroundColor: Colors.transparent,
          statusBarBackgroundColor: isDark
              ? AppColors.darkBackground
              : AppColors.background,
          statusBarForegroundColor: isDark ? Colors.white : Colors.black,
          resizeToAvoidBottomInset: false,
          builder: (context, data) {
            return HomeOwnerFullBleedRouteBody(
              backdrop: isDark
                  ? AppColors.darkBackground
                  : AppColors.background,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      homeOwnerTabletInset(data),
                      data.sy(59),
                      homeOwnerTabletInset(data),
                      0,
                    ),
                    child: Column(
                      children: [
                        BlocBuilder<
                          HomeownerNotificationsCubit,
                          HomeownerNotificationsState
                        >(
                          builder: (context, state) {
                            return _TopBar(
                              data: data,
                              unreadCount: state.unreadItems.length,
                              markingRead: state.markingRead,
                              onMarkAllRead: () => context
                                  .read<HomeownerNotificationsCubit>()
                                  .markAllRead(),
                            );
                          },
                        ),
                        SizedBox(height: data.sy(20)),
                        Expanded(
                          child: _NotificationsBody(userId: userId, data: data),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: Material(
                      type: MaterialType.transparency,
                      child: HomeOwnerBottomNav(
                        data: data,
                        activeTab: HomeOwnerNavTab.home,
                        disableActiveState: true,
                        useViewPaddingBottomInset: true,
                        onTabSelected: (index) =>
                            HomeOwnerBottomNav.navigateToDashboardTab(
                              context,
                              index,
                            ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  ({
    Color bubble,
    Color icon,
    IconData iconData,
    String? svgAsset,
    bool flipSvg,
  })
  _resolveStyle(HomeownerNotificationItem item) {
    final title = item.title.toLowerCase();
    final message = item.message.toLowerCase();
    final action = item.action;

    if (parseHomeownerNotificationAction(action) ==
            HomeownerNotificationAction.bidReceived ||
        title.contains('new bid') ||
        message.contains('submitted a bid')) {
      return (
        bubble: const Color(0xFFFFF8E1),
        icon: AppColors.primaryGrStart,
        iconData: Icons.gavel_outlined,
        svgAsset: _newBidIconSvg,
        flipSvg: true,
      );
    }

    if (title.contains('estimate saved') ||
        (title.contains('estimate') && message.contains('my estimates'))) {
      return (
        bubble: const Color(0xFFDCFCE7),
        icon: const Color(0xFF166534),
        iconData: Icons.folder_rounded,
        svgAsset: null,
        flipSvg: false,
      );
    }

    if (title.contains('project posted') ||
        message.contains('marketplace') ||
        message.contains('fabricators can bid')) {
      return (
        bubble: const Color(0xFFE0F2FE),
        icon: const Color(0xFF0369A1),
        iconData: Icons.storefront_outlined,
        svgAsset: null,
        flipSvg: false,
      );
    }

    if (item.type == 'success' ||
        title.contains('completed') ||
        title.contains('success')) {
      return (
        bubble: const Color(0xFFDCFCE7),
        icon: const Color(0xFF166534),
        iconData: Icons.task_alt_rounded,
        svgAsset: null,
        flipSvg: false,
      );
    }
    if (item.type == 'warning' ||
        title.contains('different') ||
        title.contains('cost')) {
      return (
        bubble: const Color(0xFFFEFBDA),
        icon: const Color(0xFFCC7A00),
        iconData: Icons.warning_amber_rounded,
        svgAsset: null,
        flipSvg: false,
      );
    }
    return (
      bubble: const Color(0xFFE0F2FE),
      icon: const Color(0xFF0369A1),
      iconData: Icons.info_outline_rounded,
      svgAsset: null,
      flipSvg: false,
    );
  }
}

class _NotificationPermissionGate extends StatefulWidget {
  const _NotificationPermissionGate({
    required this.requestPermission,
    required this.child,
  });

  final bool requestPermission;
  final Widget child;

  @override
  State<_NotificationPermissionGate> createState() =>
      _NotificationPermissionGateState();
}

class _NotificationPermissionGateState
    extends State<_NotificationPermissionGate> {
  @override
  void initState() {
    super.initState();
    if (widget.requestPermission) {
      unawaited(
        NotificationService.instance.initialize(requestPermissions: true),
      );
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _NotificationsBody extends StatelessWidget {
  const _NotificationsBody({required this.userId, required this.data});

  final String? userId;
  final ResponsivePageData data;

  String _formatTimeAgo(DateTime? date) {
    if (date == null) return '';
    final now = DateTime.now();
    final difference = now.difference(date);
    if (difference.inDays > 7) {
      return '${date.day}/${date.month}/${date.year}';
    }
    if (difference.inDays > 0) return '${difference.inDays}d ago';
    if (difference.inHours > 0) return '${difference.inHours}h ago';
    if (difference.inMinutes > 0) return '${difference.inMinutes}m ago';
    return 'Just now';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final mutedText = isDark
        ? AppColors.darkMutedText
        : const Color(0xFF6B7280);
    final scrollNavPad = HomeOwnerStackedNavLayout.scrollBottomOnly(
      context,
      data,
    );

    if (userId == null || userId!.isEmpty) {
      return Padding(
        padding: scrollNavPad,
        child: Center(
          child: Text(
            'Sign in to view notifications',
            style: TextStyle(
              fontSize: data.sp(15).clamp(13.0, 15.0),
              color: mutedText,
            ),
          ),
        ),
      );
    }

    return BlocBuilder<
      HomeownerNotificationsCubit,
      HomeownerNotificationsState
    >(
      builder: (context, state) {
        if (state.loading && state.items.isEmpty) {
          return _notificationListLoadingPlaceholder(context, data);
        }

        if (state.items.isEmpty && state.error != null) {
          return Padding(
            padding: scrollNavPad,
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.wifi_off_rounded,
                    size: data.sr(48).clamp(40.0, 52.0),
                    color: isDark
                        ? AppColors.darkBorder
                        : const Color(0xFFD1D5DB),
                  ),
                  SizedBox(height: data.sy(16)),
                  Text(
                    'Could not load notifications',
                    style: TextStyle(
                      fontSize: data.sp(15).clamp(13.0, 15.0),
                      color: mutedText,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        if (state.items.isEmpty) {
          return Padding(
            padding: scrollNavPad,
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.notifications_none_rounded,
                    size: data.sr(52).clamp(44.0, 56.0),
                    color: isDark
                        ? AppColors.darkBorder
                        : const Color(0xFFD1D5DB),
                  ),
                  SizedBox(height: data.sy(14)),
                  Text(
                    'No notifications yet',
                    style: TextStyle(
                      fontSize: data.sp(16).clamp(14.0, 16.0),
                      color: mutedText,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        final page = const HomeownerNotificationPage();
        return ListView.separated(
          physics: const ClampingScrollPhysics(),
          padding: scrollNavPad,
          itemCount: state.items.length,
          separatorBuilder: (_, _) => SizedBox(height: data.sy(12)),
          itemBuilder: (context, index) {
            final item = state.items[index];
            final style = page._resolveStyle(item);
            return _NotificationCard(
              data: data,
              title: item.title,
              message: item.message,
              time: _formatTimeAgo(item.createdAt),
              bubbleColor: style.bubble,
              iconColor: style.icon,
              icon: style.iconData,
              svgAsset: style.svgAsset,
              flipSvgAsset: style.flipSvg,
              isRead: item.isRead,
              onTap: () async {
                if (!item.isRead) {
                  await context
                      .read<HomeownerNotificationsCubit>()
                      .markNotificationRead(item.id);
                }
                if (!context.mounted) return;
                await navigateFromHomeOwnerNotificationData(
                  context,
                  userId: userId!,
                  data: item.data,
                );
              },
            );
          },
        );
      },
    );
  }

  static Widget _notificationListLoadingPlaceholder(
    BuildContext context,
    ResponsivePageData data,
  ) {
    final scrollNavPad = HomeOwnerStackedNavLayout.scrollBottomOnly(
      context,
      data,
    );
    return ListView.separated(
      physics: const ClampingScrollPhysics(),
      padding: scrollNavPad,
      itemCount: 6,
      separatorBuilder: (_, _) => SizedBox(height: data.sy(12)),
      itemBuilder: (context, _) => _NotificationSkeletonTile(data: data),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.data,
    required this.unreadCount,
    required this.markingRead,
    required this.onMarkAllRead,
  });

  final ResponsivePageData data;
  final int unreadCount;
  final bool markingRead;
  final VoidCallback onMarkAllRead;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HomeOwnerBackTitleHeaderRow(
          data: data,
          title: 'Notification',
          onBack: () {
            if (Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
              return;
            }
            AppRouter.go(context, AppRouter.homeOwnerInterface);
          },
        ),
        if (unreadCount > 0) ...[
          SizedBox(height: data.sy(6)),
          Align(
            alignment: Alignment.centerRight,
            child: InkWell(
              onTap: markingRead ? null : onMarkAllRead,
              borderRadius: BorderRadius.circular(data.sr(10)),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: data.sx(4),
                  vertical: data.sy(2),
                ),
                child: markingRead
                    ? SizedBox(
                        width: data.sr(18),
                        height: data.sr(18),
                        child: const Center(
                          child: CircularProgressIndicator(
                            strokeWidth: 1.5,
                            color: Color(0xFF4C8F70),
                          ),
                        ),
                      )
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.brush_rounded,
                            size: data.sr(17).clamp(15.0, 19.0),
                            color: const Color(0xFF4C8F70),
                          ),
                          SizedBox(width: data.sx(6)),
                          Text(
                            'Mark all as read',
                            style: TextStyle(
                              fontSize: data.sp(12).clamp(10.0, 12.0),
                              color: const Color(0xFF4C8F70),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _NotificationSkeletonTile extends StatelessWidget {
  const _NotificationSkeletonTile({required this.data});

  final ResponsivePageData data;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      height: data.sy(100).clamp(92.0, 108.0),
      padding: EdgeInsets.symmetric(horizontal: data.sx(14)),
      decoration: BoxDecoration(
        color: (isDark ? AppColors.darkSurface : Colors.white).withValues(
          alpha: isDark ? 0.92 : 0.75,
        ),
        borderRadius: BorderRadius.circular(data.sr(20)),
      ),
      child: Row(
        children: [
          Container(
            width: data.sr(72).clamp(62.0, 72.0),
            height: data.sr(72).clamp(62.0, 72.0),
            decoration: BoxDecoration(
              color: isDark
                  ? AppColors.darkSurfaceElevated
                  : const Color(0xFFE2E8E4),
              shape: BoxShape.circle,
            ),
          ),
          SizedBox(width: data.sx(18)),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: data.sy(13).clamp(10.0, 14.0),
                  width: data.sx(180).clamp(120.0, 220.0),
                  decoration: BoxDecoration(
                    color: isDark
                        ? AppColors.darkBorder
                        : const Color(0xFFDCE3DF),
                    borderRadius: BorderRadius.circular(data.sr(4)),
                  ),
                ),
                SizedBox(height: data.sy(10)),
                Container(
                  height: data.sy(10).clamp(8.0, 12.0),
                  width: double.infinity,
                  margin: EdgeInsets.only(right: data.sx(36)),
                  decoration: BoxDecoration(
                    color: isDark
                        ? AppColors.darkSurfaceElevated
                        : const Color(0xFFE8EEEB),
                    borderRadius: BorderRadius.circular(data.sr(4)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({
    required this.data,
    required this.title,
    required this.message,
    required this.time,
    required this.bubbleColor,
    required this.iconColor,
    required this.icon,
    required this.isRead,
    required this.onTap,
    this.svgAsset,
    this.flipSvgAsset = false,
  });

  final ResponsivePageData data;
  final String title;
  final String message;
  final String time;
  final Color bubbleColor;
  final Color iconColor;
  final IconData icon;
  final bool isRead;
  final VoidCallback onTap;
  final String? svgAsset;
  final bool flipSvgAsset;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(data.sr(20)),
      child: Container(
        height: data.sy(100).clamp(92.0, 108.0),
        padding: EdgeInsets.symmetric(horizontal: data.sx(14)),
        decoration: BoxDecoration(
          color: isRead
              ? (isDark
                    ? AppColors.darkSurface
                    : const Color.fromRGBO(255, 255, 255, 0.7))
              : (isDark ? AppColors.darkSurfaceElevated : Colors.white),
          borderRadius: BorderRadius.circular(data.sr(20)),
          boxShadow: isRead
              ? const []
              : const [
                  BoxShadow(
                    color: Color(0x0A000000),
                    blurRadius: 10,
                    offset: Offset(0, 4),
                  ),
                ],
        ),
        child: Row(
          children: [
            Container(
              width: data.sr(72).clamp(62.0, 72.0),
              height: data.sr(72).clamp(62.0, 72.0),
              decoration: BoxDecoration(
                color: bubbleColor,
                shape: BoxShape.circle,
              ),
              child: svgAsset != null
                  ? Padding(
                      padding: EdgeInsets.all(data.sr(16).clamp(12.0, 18.0)),
                      child: Transform.flip(
                        flipX: flipSvgAsset,
                        child: SvgPicture.asset(
                          svgAsset!,
                          fit: BoxFit.contain,
                          allowDrawingOutsideViewBox: true,
                          colorFilter: ColorFilter.mode(
                            iconColor,
                            BlendMode.srcIn,
                          ),
                          errorBuilder: (context, error, stackTrace) => Icon(
                            icon,
                            color: iconColor,
                            size: data.sr(34).clamp(26.0, 34.0),
                          ),
                        ),
                      ),
                    )
                  : Transform.flip(
                      flipX: flipSvgAsset,
                      child: Icon(
                        icon,
                        color: iconColor,
                        size: data.sr(34).clamp(26.0, 34.0),
                      ),
                    ),
            ),
            SizedBox(width: data.sx(18)),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: isRead ? FontWeight.w500 : FontWeight.w700,
                      fontSize: data.sp(14).clamp(12.0, 14.0),
                      color: isDark
                          ? AppColors.darkText
                          : const Color(0xFF1F1F39),
                      height: 1.2,
                    ),
                  ),
                  if (message.isNotEmpty) ...[
                    SizedBox(height: data.sy(4)),
                    Text(
                      message,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w400,
                        fontSize: data.sp(12).clamp(10.0, 12.0),
                        color: isDark
                            ? AppColors.darkMutedText
                            : const Color(0xFF6B7280),
                      ),
                    ),
                  ],
                  SizedBox(height: data.sy(8)),
                  Text(
                    time,
                    style: TextStyle(
                      fontWeight: FontWeight.w400,
                      fontSize: data.sp(12).clamp(10.0, 12.0),
                      color: isDark
                          ? AppColors.darkMutedText
                          : const Color(0xFFA9A9A9),
                    ),
                  ),
                ],
              ),
            ),
            if (!isRead)
              Container(
                width: data.sr(8),
                height: data.sr(8),
                decoration: const BoxDecoration(
                  color: Color(0xFF4C8F70),
                  shape: BoxShape.circle,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
