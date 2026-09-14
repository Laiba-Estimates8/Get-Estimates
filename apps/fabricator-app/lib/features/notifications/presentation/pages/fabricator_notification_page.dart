import 'package:app/core/di/injector.dart';
import 'package:app/core/router/app_router.dart';
import 'package:app/core/router/route_payloads.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/notifications/domain/entities/fabricator_notification_item.dart';
import 'package:app/features/notifications/domain/entities/notifications_snapshot.dart';
import 'package:app/features/notifications/presentation/cubit/notifications_cubit.dart';
import 'package:app/shared/widgets/responsive_page.dart';
import 'package:flutter/material.dart';
import 'package:app/features/notifications/application/notification_destination.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_estimates_stories/get_estimates_stories.dart';
import 'package:go_router/go_router.dart';

class FabricatorNotificationPage extends StatelessWidget {
  const FabricatorNotificationPage({
    super.key,
    this.payload = const FabricatorOriginRoutePayload(),
  });

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;
  final FabricatorOriginRoutePayload payload;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<NotificationsCubit>()..start(),
      child: Builder(
        builder: (context) {
          final isDark = AppColors.isDark(context);
          return ResponsivePage(
            designWidth: _designWidth,
            designHeight: _designHeight,
            backgroundColor: AppColors.pageBackground(context),
            statusBarForegroundColor: isDark ? Colors.white : Colors.black,
            builder: (context, data) {
              return Scaffold(
                backgroundColor: AppColors.pageBackground(context),
                appBar: AppBar(
                  title: const Text('Notifications'),
                  leading: BackButton(
                    onPressed: () {
                      if (context.canPop()) {
                        context.pop();
                      } else {
                        context.goNamed(AppRouter.roleSelection);
                      }
                    },
                  ),
                ),
                body: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: BlocBuilder<NotificationsCubit, NotificationsState>(
                    builder: (context, state) =>
                        _NotificationBody(data: data, state: state),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _NotificationBody extends StatelessWidget {
  const _NotificationBody({required this.data, required this.state});

  final ResponsivePageData data;
  final NotificationsState state;

  @override
  Widget build(BuildContext context) {
    final snapshot = state.snapshot;
    final padding = EdgeInsets.only(
      top: 12,
      bottom: MediaQuery.paddingOf(context).bottom + 24,
    );

    if (state.loading && snapshot.items.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFF4C8F70)),
      );
    }

    if (state.error != null && snapshot.items.isEmpty) {
      return _NotificationEmptyState(
        data: data,
        title: 'Notifications are unavailable right now',
        message: state.error!,
      );
    }

    if (snapshot.availability == NotificationsAvailability.requiresSignIn) {
      return const _NotificationEmptyState(
        title: 'Sign in to view notifications',
        message: 'Your recent updates will appear here once you are signed in.',
      );
    }

    if (snapshot.items.isEmpty) {
      return const _NotificationEmptyState(
        title: 'No notifications yet',
        message: 'We will show estimate, project, and account updates here.',
      );
    }

    return Column(
      children: [
        if (state.error != null)
          Padding(padding: const EdgeInsets.all(8), child: Text(state.error!)),
        Expanded(
          child: ListView.separated(
            physics: const ClampingScrollPhysics(),
            padding: padding,
            itemCount: snapshot.items.length,
            separatorBuilder: (_, _) => SizedBox(height: data.sy(20)),
            itemBuilder: (context, index) =>
                _NotificationCard(data: data, item: snapshot.items[index]),
          ),
        ),
      ],
    );
  }
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({required this.data, required this.item});

  final ResponsivePageData data;
  final FabricatorNotificationItem item;

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final bubbleColor = _bubbleColorForType(item.type);
    final iconColor = _iconColorForType(item.type);
    return InkWell(
      borderRadius: BorderRadius.circular(data.sr(20)),
      onTap: () {
        context.read<NotificationsCubit>().markRead(item.id);
        if (item.action == 'story_reply' || item.action == 'story_reaction') {
          PendingStoryLaunch.schedule(
            storyId: item.storyId,
            ownerId: item.ownerId,
          );
          context.goNamed(AppRouter.fabricatorInterface);
        } else if (notificationDestination(item.navigationData) !=
            AppRouter.fabricatorNotifications) {
          context.push(
            notificationDestination(item.navigationData),
            extra: notificationArguments(item.navigationData),
          );
        } else {
          showDialog<void>(
            context: context,
            builder: (context) => AlertDialog(
              title: Text(item.title),
              content: SingleChildScrollView(child: Text(item.body)),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Close'),
                ),
              ],
            ),
          );
        }
      },
      child: Container(
        constraints: const BoxConstraints(minHeight: 110),
        padding: EdgeInsets.symmetric(horizontal: data.sx(14), vertical: 14),
        decoration: BoxDecoration(
          color: isDark
              ? AppColors.darkSurface.withValues(alpha: 0.92)
              : const Color.fromRGBO(255, 255, 255, 0.7),
          borderRadius: BorderRadius.circular(data.sr(20)),
          border: Border.all(
            color: isDark ? AppColors.darkBorder : Colors.transparent,
          ),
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
              child: Icon(
                item.isRead
                    ? Icons.notifications_none_rounded
                    : Icons.notifications_active_rounded,
                color: iconColor,
                size: data.sr(34).clamp(26.0, 34.0),
              ),
            ),
            SizedBox(width: data.sx(18)),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: data.sp(14).clamp(12.0, 14.0),
                      color: AppColors.textFor(context),
                      height: 1.2,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (item.body.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      item.body,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.textFor(context),
                        fontSize: 13,
                      ),
                    ),
                  ],
                  SizedBox(height: data.sy(8)),
                  Text(
                    _formatTimeAgo(item.createdAt),
                    style: TextStyle(
                      fontWeight: FontWeight.w400,
                      fontSize: data.sp(12).clamp(10.0, 12.0),
                      color: AppColors.mutedFor(context),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NotificationEmptyState extends StatelessWidget {
  const _NotificationEmptyState({
    required this.title,
    required this.message,
    this.data,
  });

  final ResponsivePageData? data;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final scaleData = data;
    final titleSize = scaleData?.sp(18).clamp(16.0, 18.0) ?? 18.0;
    final bodySize = scaleData?.sp(13).clamp(12.0, 13.0) ?? 13.0;
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: scaleData?.sx(24) ?? 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.notifications_none_rounded,
              size: scaleData?.sr(42).clamp(36.0, 42.0) ?? 42,
              color: AppColors.mutedFor(context),
            ),
            SizedBox(height: scaleData?.sy(14) ?? 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.textFor(context),
                fontSize: titleSize,
                fontWeight: FontWeight.w600,
              ),
            ),
            SizedBox(height: scaleData?.sy(8) ?? 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.mutedFor(context),
                fontSize: bodySize,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Color _bubbleColorForType(String type) {
  switch (type) {
    case 'project_posted':
      return const Color(0xFFDCFCE7);
    case 'estimate_saved':
      return const Color(0xFFFEFBDA);
    default:
      return const Color(0xFFE8F1EE);
  }
}

Color _iconColorForType(String type) {
  switch (type) {
    case 'project_posted':
      return const Color(0xFF4A5565);
    case 'estimate_saved':
      return const Color(0xFFCC7A00);
    default:
      return const Color(0xFF2E6A53);
  }
}

String _formatTimeAgo(DateTime? value) {
  if (value == null) {
    return 'Just now';
  }
  final diff = DateTime.now().difference(value);
  if (diff.inMinutes < 1) {
    return 'Just now';
  }
  if (diff.inMinutes < 60) {
    final minutes = diff.inMinutes;
    return '$minutes min${minutes == 1 ? '' : 's'} ago';
  }
  if (diff.inHours < 24) {
    final hours = diff.inHours;
    return '$hours hour${hours == 1 ? '' : 's'} ago';
  }
  final days = diff.inDays;
  return '$days day${days == 1 ? '' : 's'} ago';
}
