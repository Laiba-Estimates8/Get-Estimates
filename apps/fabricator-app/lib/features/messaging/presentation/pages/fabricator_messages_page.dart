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
        backgroundColor: isDark
            ? AppColors.darkBackground
            : const Color(0xFFF0F5F3),
        statusBarForegroundColor: isDark ? Colors.white : Colors.black,
        builder: (context, data) {
          final contentWidth = (data.width * 0.92).clamp(320.0, 860.0);
          final horizontalInset = ((data.width - contentWidth) / 2).clamp(
            16.0,
            72.0,
          );
          return BlocBuilder<MessagesCubit, MessagesState>(
            builder: (context, state) {
              final snapshot = state.snapshot;
              if (state.loading && snapshot.threads.isEmpty) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.availability ==
                  MessagingAvailability.requiresSignIn) {
                return FabricatorStackedRouteWithBottomChrome(
                  backdrop: isDark
                      ? AppColors.darkBackground
                      : const Color(0xFFF0F5F3),
                  main: Padding(
                    padding: EdgeInsets.fromLTRB(
                      horizontalInset,
                      data.sy(59),
                      horizontalInset,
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

              final supportThread = _supportThread(snapshot.threads);
              final projectThreads = _projectThreads(snapshot.threads);

              return FabricatorStackedRouteWithBottomChrome(
                backdrop: isDark
                    ? AppColors.darkBackground
                    : const Color(0xFFF0F5F3),
                main: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        horizontalInset,
                        data.sy(59) + 3,
                        horizontalInset,
                        0,
                      ),
                      child: _buildTopBar(context, data),
                    ),
                    SizedBox(height: data.sy(20)),
                    Expanded(
                      child: Container(
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: isDark ? AppColors.darkSurface : Colors.white,
                          borderRadius: BorderRadius.vertical(
                            top: Radius.circular(data.sr(24)),
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: ListView(
                          physics: const ClampingScrollPhysics(),
                          padding: EdgeInsets.fromLTRB(
                            horizontalInset,
                            data.sy(16),
                            horizontalInset,
                            FabricatorStackedNavLayout.scrollBottomOnly(
                              context,
                              data,
                            ).bottom,
                          ),
                          children: [
                            if (state.error != null &&
                                supportThread == null &&
                                projectThreads.isEmpty)
                              Padding(
                                padding: EdgeInsets.only(bottom: data.sy(14)),
                                child: Text(
                                  state.error!,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: AppColors.mutedFor(context),
                                    fontSize: data.sp(13).clamp(12.0, 13.0),
                                  ),
                                ),
                              ),
                            if (supportThread != null)
                              _ThreadTile(
                                data: data,
                                icon: Icons.support_agent_rounded,
                                title: supportThread.title,
                                preview: supportThread.preview.isNotEmpty
                                    ? supportThread.preview
                                    : 'Hello! How can we help you today?',
                                timeLabel: _threadTimeLabel(
                                  supportThread.updatedAt,
                                ),
                                unreadCount: supportThread.unreadCount,
                                emphasize: supportThread.unread,
                                onTap: () => _openThread(
                                  context,
                                  snapshot.currentUserId,
                                  supportThread,
                                ),
                              ),
                            if (supportThread != null &&
                                projectThreads.isNotEmpty)
                              SizedBox(height: data.sy(10).clamp(8.0, 12.0)),
                            ...projectThreads.asMap().entries.map((entry) {
                              final index = entry.key;
                              final item = entry.value;
                              return Padding(
                                padding: EdgeInsets.only(
                                  bottom: index == projectThreads.length - 1
                                      ? 0
                                      : data.sy(10).clamp(8.0, 12.0),
                                ),
                                child: _ThreadTile(
                                  data: data,
                                  icon:
                                      item.type ==
                                          MessagingThreadType.publicLead
                                      ? Icons.mark_email_read_outlined
                                      : Icons.handyman_outlined,
                                  title: item.title,
                                  preview: item.sender.trim().isEmpty
                                      ? item.preview
                                      : '${item.sender} · ${item.preview}',
                                  timeLabel: _threadTimeLabel(item.updatedAt),
                                  unreadCount: item.unreadCount,
                                  emphasize: item.unread,
                                  onTap: () => _openThread(
                                    context,
                                    snapshot.currentUserId,
                                    item,
                                  ),
                                ),
                              );
                            }),
                            if (supportThread == null && projectThreads.isEmpty)
                              Padding(
                                padding: EdgeInsets.only(top: data.sy(34)),
                                child: _EmptyThreadsState(data: data),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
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

  MessageInboxThread? _supportThread(List<MessageInboxThread> threads) {
    for (final thread in threads) {
      if (thread.type == MessagingThreadType.support) {
        return thread;
      }
    }
    return null;
  }

  List<MessageInboxThread> _projectThreads(List<MessageInboxThread> threads) {
    return threads
        .where(
          (thread) =>
              thread.type == MessagingThreadType.bid ||
              thread.type == MessagingThreadType.publicLead,
        )
        .toList(growable: false);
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
    if (thread.type == MessagingThreadType.publicLead) {
      final publicThreadId = thread.publicThreadId?.trim() ?? thread.threadId;
      if (publicThreadId.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Conversation is not available yet.')),
        );
        return;
      }
      context.pushNamed(
        AppRouter.fabricatorPublicLeadChat,
        extra: <String, dynamic>{
          'threadId': publicThreadId,
          'peerTitle': thread.peerTitle?.trim().isNotEmpty == true
              ? thread.peerTitle!.trim()
              : 'Homeowner',
          AppRouter.fabricatorPopRouteKey: AppRouter.fabricatorMessages,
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
        final popRoute = RouteArgs.string(
          args,
          AppRouter.fabricatorPopRouteKey,
        );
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

class _ThreadTile extends StatelessWidget {
  const _ThreadTile({
    required this.data,
    required this.icon,
    required this.title,
    required this.preview,
    required this.timeLabel,
    required this.unreadCount,
    required this.emphasize,
    required this.onTap,
  });

  final ResponsivePageData data;
  final IconData icon;
  final String title;
  final String preview;
  final String timeLabel;
  final int unreadCount;
  final bool emphasize;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    return Material(
      color: isDark ? AppColors.darkSurface : Colors.white,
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: data.sr(48).clamp(44.0, 52.0),
                height: data.sr(48).clamp(44.0, 52.0),
                decoration: BoxDecoration(
                  color: isDark
                      ? AppColors.darkSurfaceElevated
                      : const Color(0xFFF0F5F3),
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
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: isDark
                                  ? AppColors.darkText
                                  : const Color(0xFF1F2937),
                              fontSize: data.sp(14).clamp(13.0, 14.0),
                              fontWeight: emphasize
                                  ? FontWeight.w700
                                  : FontWeight.w600,
                            ),
                          ),
                        ),
                        if (timeLabel.isNotEmpty || unreadCount > 0)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (timeLabel.isNotEmpty)
                                Text(
                                  timeLabel,
                                  style: TextStyle(
                                    color: isDark
                                        ? AppColors.darkMutedText
                                        : const Color(0xFF9CA3AF),
                                    fontSize: data.sp(11).clamp(10.0, 11.0),
                                    fontWeight: FontWeight.w400,
                                  ),
                                ),
                              if (unreadCount > 0) ...[
                                SizedBox(width: data.sx(8)),
                                Container(
                                  decoration: const BoxDecoration(
                                    color: AppColors.primaryGrStart,
                                    shape: BoxShape.circle,
                                  ),
                                  width: data.sr(8).clamp(7.0, 9.0),
                                  height: data.sr(8).clamp(7.0, 9.0),
                                ),
                              ],
                            ],
                          ),
                      ],
                    ),
                    SizedBox(height: data.sy(5)),
                    Text(
                      preview,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: isDark
                            ? AppColors.darkMutedText
                            : const Color(0xFF6B7280),
                        fontSize: data.sp(12).clamp(11.0, 12.0),
                        fontWeight: FontWeight.w400,
                        height: 1.35,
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
}

class _EmptyThreadsState extends StatelessWidget {
  const _EmptyThreadsState({required this.data});

  final ResponsivePageData data;

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: data.sx(18)),
        child: Column(
          children: [
            Container(
              width: data.sr(64).clamp(56.0, 70.0),
              height: data.sr(64).clamp(56.0, 70.0),
              decoration: BoxDecoration(
                color: isDark
                    ? AppColors.darkSurfaceElevated
                    : const Color(0xFFF0F5F3),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.chat_bubble_outline_rounded,
                color: AppColors.primaryGrStart,
                size: data.sr(28).clamp(24.0, 30.0),
              ),
            ),
            SizedBox(height: data.sy(14)),
            Text(
              'No chats yet',
              style: TextStyle(
                color: AppColors.textFor(context),
                fontSize: data.sp(16).clamp(14.0, 16.0),
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(height: data.sy(6)),
            Text(
              'Your support conversation and project chats will appear here.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.mutedFor(context),
                fontSize: data.sp(12).clamp(11.0, 12.0),
                height: 1.4,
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
