import 'package:app/core/di/injector.dart';
import 'package:app/core/navigation/route_args.dart';
import 'package:app/core/router/app_router.dart';
import 'package:app/core/router/route_payloads.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/messaging/domain/entities/messaging_models.dart';
import 'package:app/features/messaging/presentation/cubit/messages_cubit.dart';
import 'package:app/features/shell/presentation/widgets/fabricator_back_title_header_row.dart';
import 'package:app/features/shell/presentation/widgets/fabricator_bottom_nav.dart';
import 'package:app/shared/widgets/responsive_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

class FabricatorMessagesPage extends StatelessWidget {
  const FabricatorMessagesPage({super.key});

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);

    return BlocProvider(
      create: (_) => getIt<MessagesCubit>()..start(),
      child: ResponsivePage(
        designWidth: _designWidth,
        designHeight: _designHeight,
        backgroundColor: AppColors.pageBackground(context),
        statusBarForegroundColor: isDark ? Colors.white : Colors.black,
        builder: (context, data) {
          return BlocBuilder<MessagesCubit, MessagesState>(
            builder: (context, state) {
              final snapshot = state.snapshot;
              if (state.loading && snapshot.threads.isEmpty) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.availability == MessagingAvailability.requiresSignIn) {
                return FabricatorStackedRouteWithBottomChrome(
                  backdrop: AppColors.pageBackground(context),
                  main: Padding(
                    padding: EdgeInsets.fromLTRB(
                      data.sx(16),
                      data.sy(59),
                      data.sx(16),
                      0,
                    ),
                    child: Column(
                      children: [
                        _buildTopBar(context, data),
                        const Spacer(),
                        Center(
                          child: Text(
                            'Sign in to view your messages.',
                            style: TextStyle(
                              color: AppColors.textFor(context),
                              fontSize: data.sp(14).clamp(13.0, 16.0),
                            ),
                          ),
                        ),
                        const Spacer(),
                      ],
                    ),
                  ),
                  bottom: FabricatorBottomNav(
                    data: data,
                    activeTab: FabricatorNavTab.profile,
                    disableActiveState: true,
                  ),
                );
              }
              if (snapshot.availability == MessagingAvailability.forbidden) {
                return _FabricatorAccessDenied(
                  data: data,
                  message:
                      'This screen is available for Fabricator accounts only.',
                );
              }

              final threads = snapshot.threads;
              return FabricatorStackedRouteWithBottomChrome(
                backdrop: AppColors.pageBackground(context),
                main: Padding(
                  padding: EdgeInsets.fromLTRB(
                    data.sx(16),
                    data.sy(59),
                    data.sx(16),
                    0,
                  ),
                  child: Column(
                    children: [
                      _buildTopBar(context, data),
                      SizedBox(height: data.sy(20)),
                      if (state.error != null && threads.isEmpty)
                        Padding(
                          padding: EdgeInsets.only(bottom: data.sy(10)),
                          child: Text(
                            state.error!,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppColors.mutedFor(context),
                              fontSize: data.sp(13).clamp(12.0, 13.0),
                            ),
                          ),
                        ),
                      Expanded(
                        child: ListView.separated(
                          padding:
                              FabricatorStackedNavLayout.scrollBottomOnly(
                                context,
                                data,
                              ).add(EdgeInsets.only(bottom: data.sy(14))),
                          itemCount: threads.length,
                          separatorBuilder: (_, _) =>
                              SizedBox(height: data.sy(16)),
                          itemBuilder: (context, index) => _MessageCard(
                            data: data,
                            item: threads[index],
                            onTap: () => _openThread(
                              context,
                              snapshot.currentUserId,
                              threads[index],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                bottom: FabricatorBottomNav(
                  data: data,
                  activeTab: FabricatorNavTab.profile,
                  disableActiveState: true,
                ),
              );
            },
          );
        },
      ),
    );
  }

  void _openThread(
    BuildContext context,
    String currentUserId,
    MessageInboxThread thread,
  ) {
    if (thread.type == MessagingThreadType.support) {
      context.pushNamed(
        AppRouter.fabricatorLiveChat,
        extra: {
          AppRouter.fabricatorPopRouteKey: AppRouter.fabricatorMessages,
          'mode': 'support',
          'title': 'Support',
        },
      );
      return;
    }
    final bidProjectId = thread.bidProjectId ?? '';
    if (bidProjectId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Project is not available for chat yet.')),
      );
      return;
    }
    context.pushNamed(
      AppRouter.fabricatorBidChat,
      extra: BidChatRoutePayload(
        bidProjectId: bidProjectId,
        vendorId: currentUserId,
        peerTitle: thread.peerTitle?.trim().isNotEmpty == true
            ? thread.peerTitle!.trim()
            : 'Customer',
      ),
    );
  }

  Widget _buildTopBar(BuildContext context, ResponsivePageData data) {
    return FabricatorBackTitleHeaderRow(
      data: data,
      title: 'Messages',
      onBack: () {
        final args = RouteArgs.fromContext(context);
        final popRoute = RouteArgs.string(args, AppRouter.fabricatorPopRouteKey);
        if (context.canPop()) {
          context.pop();
          return;
        }
        context.goNamed(popRoute ?? AppRouter.fabricatorProfile);
      },
    );
  }
}

String _threadTimeLabel(DateTime? createdAt) {
  if (createdAt == null) return '';
  final diff = DateTime.now().difference(createdAt);
  if (diff.inMinutes < 1) return 'Now';
  if (diff.inHours < 1) return '${diff.inMinutes}m';
  if (diff.inHours < 24) return '${diff.inHours}h';
  if (diff.inDays < 7) return '${diff.inDays}d';
  return DateFormat.MMMd().format(createdAt);
}

class _MessageCard extends StatelessWidget {
  const _MessageCard({
    required this.data,
    required this.item,
    required this.onTap,
  });

  final ResponsivePageData data;
  final MessageInboxThread item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final bubble = isDark
        ? AppColors.darkSurface.withValues(alpha: 0.92)
        : const Color.fromRGBO(255, 255, 255, 0.72);
    return InkWell(
      borderRadius: BorderRadius.circular(data.sr(18)),
      onTap: onTap,
      child: Container(
        height: data.sy(92).clamp(88.0, 104.0),
        padding: EdgeInsets.symmetric(
          horizontal: data.sx(14),
          vertical: data.sy(12),
        ),
        decoration: BoxDecoration(
          color: bubble,
          borderRadius: BorderRadius.circular(data.sr(20)),
          border: Border.all(
            color: isDark ? AppColors.darkBorder : Colors.transparent,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: data.sr(44).clamp(40.0, 50.0),
              height: data.sr(44).clamp(40.0, 50.0),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: AppColors.primaryGrGradient,
              ),
              child: Icon(
                item.type == MessagingThreadType.support
                    ? Icons.support_agent_rounded
                    : Icons.mail_outline_rounded,
                color: Colors.white,
                size: data.sr(20),
              ),
            ),
            SizedBox(width: data.sx(14)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: data.sp(13).clamp(11.0, 13.0),
                            fontWeight: FontWeight.w600,
                            color: AppColors.textFor(context),
                          ),
                        ),
                      ),
                      if (item.unreadCount > 0)
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: data.sx(8),
                            vertical: data.sy(2),
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primaryGrStart,
                            borderRadius: BorderRadius.circular(data.sr(999)),
                          ),
                          child: Text(
                            item.unreadCount.toString(),
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                              fontSize: data.sp(10).clamp(9.0, 10.0),
                            ),
                          ),
                        ),
                    ],
                  ),
                  SizedBox(height: data.sy(6)),
                  Text(
                    item.sender,
                    style: TextStyle(
                      color: isDark
                          ? AppColors.darkMutedText
                          : const Color(0xFF6D6D6D),
                      fontSize: data.sp(11).clamp(10.0, 11.0),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  SizedBox(height: data.sy(3)),
                  Text(
                    item.preview,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: isDark
                          ? AppColors.darkMutedText
                          : const Color(0xFF6A6A6A),
                      fontSize: data.sp(11).clamp(10.0, 11.0),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: data.sx(10)),
            Text(
              _threadTimeLabel(item.updatedAt),
              style: TextStyle(
                color: isDark
                    ? AppColors.darkMutedText
                    : const Color(0xFF8D8D8D),
                fontSize: data.sp(10).clamp(9.0, 10.0),
                fontWeight: item.unread ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FabricatorAccessDenied extends StatelessWidget {
  const _FabricatorAccessDenied({required this.data, required this.message});

  final ResponsivePageData data;
  final String message;

  @override
  Widget build(BuildContext context) {
    final mutedText = AppColors.isDark(context)
        ? AppColors.darkMutedText
        : const Color(0xFF6A6A6A);

    return FabricatorStackedRouteWithBottomChrome(
      backdrop: AppColors.pageBackground(context),
      main: Padding(
        padding: EdgeInsets.fromLTRB(data.sx(16), data.sy(59), data.sx(16), 0),
        child: Center(
          child: Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: mutedText,
              fontSize: data.sp(14).clamp(12.0, 14.0),
            ),
          ),
        ),
      ),
      bottom: FabricatorBottomNav(
        data: data,
        activeTab: FabricatorNavTab.profile,
        disableActiveState: true,
      ),
    );
  }
}
