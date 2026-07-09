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

              final supportThread = _supportThread(snapshot.threads);
              final projectThreads = _projectThreads(snapshot.threads);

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
                      Expanded(
                        child: Container(
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: isDark ? AppColors.darkSurface : Colors.white,
                            borderRadius: BorderRadius.circular(data.sr(24)),
                            border: Border.all(
                              color: isDark
                                  ? AppColors.darkBorder
                                  : const Color(0xFFE8EEEB),
                            ),
                          ),
                          child: ListView(
                            physics: const ClampingScrollPhysics(),
                            padding:
                                FabricatorStackedNavLayout.scrollBottomOnly(
                                  context,
                                  data,
                                ).add(
                                  EdgeInsets.fromLTRB(
                                    data.sx(16),
                                    data.sy(18),
                                    data.sx(16),
                                    data.sy(10),
                                  ),
                                ),
                            children: [
                              Text(
                                'Chats',
                                style: TextStyle(
                                  color: AppColors.textFor(context),
                                  fontSize: data.sp(20).clamp(18.0, 22.0),
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              SizedBox(height: data.sy(4)),
                              Text(
                                'Support stays pinned on top. Project conversations appear below it.',
                                style: TextStyle(
                                  color: AppColors.mutedFor(context),
                                  fontSize: data.sp(12).clamp(11.0, 12.0),
                                  height: 1.4,
                                ),
                              ),
                              if (state.error != null &&
                                  supportThread == null &&
                                  projectThreads.isEmpty) ...[
                                SizedBox(height: data.sy(16)),
                                Text(
                                  state.error!,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: AppColors.mutedFor(context),
                                    fontSize: data.sp(13).clamp(12.0, 13.0),
                                  ),
                                ),
                              ],
                              if (supportThread != null) ...[
                                SizedBox(height: data.sy(18)),
                                _SectionLabel(data: data, label: 'Support'),
                                SizedBox(height: data.sy(10)),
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
                              ],
                              if (projectThreads.isNotEmpty) ...[
                                SizedBox(height: data.sy(20)),
                                _SectionLabel(
                                  data: data,
                                  label: 'Project chats',
                                ),
                                SizedBox(height: data.sy(10)),
                                ...projectThreads.asMap().entries.map((entry) {
                                  final index = entry.key;
                                  final item = entry.value;
                                  return Padding(
                                    padding: EdgeInsets.only(
                                      bottom: index == projectThreads.length - 1
                                          ? 0
                                          : data.sy(10),
                                    ),
                                    child: _ThreadTile(
                                      data: data,
                                      icon: Icons.handyman_outlined,
                                      title: item.title,
                                      preview: item.sender.trim().isEmpty
                                          ? item.preview
                                          : '${item.sender} · ${item.preview}',
                                      timeLabel: _threadTimeLabel(
                                        item.updatedAt,
                                      ),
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
                              ],
                              if (supportThread == null &&
                                  projectThreads.isEmpty) ...[
                                SizedBox(height: data.sy(34)),
                                _EmptyThreadsState(data: data),
                              ],
                            ],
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
        .where((thread) => thread.type == MessagingThreadType.bid)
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

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.data, required this.label});

  final ResponsivePageData data;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: TextStyle(
        color: AppColors.mutedFor(context),
        fontSize: data.sp(12).clamp(11.0, 12.0),
        fontWeight: FontWeight.w700,
        letterSpacing: 0.2,
      ),
    );
  }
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
    final tileColor = isDark
        ? AppColors.darkBackground.withValues(alpha: 0.42)
        : const Color(0xFFF5F8F6);
    final titleColor = isDark ? AppColors.darkText : const Color(0xFF1F2937);
    final previewColor = isDark
        ? AppColors.darkMutedText
        : const Color(0xFF6B7280);
    final timeColor = isDark
        ? AppColors.darkMutedText
        : const Color(0xFF9CA3AF);

    return Material(
      color: tileColor,
      borderRadius: BorderRadius.circular(data.sr(16)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(data.sr(16)),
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
                  gradient: AppColors.primaryGrGradient,
                  borderRadius: BorderRadius.circular(data.sr(12)),
                ),
                child: Icon(icon, color: Colors.white, size: data.sr(24)),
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
                              color: titleColor,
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
                                    color: timeColor,
                                    fontSize: data.sp(11).clamp(10.0, 11.0),
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              if (unreadCount > 0) ...[
                                SizedBox(width: data.sx(8)),
                                Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: data.sx(7),
                                    vertical: data.sy(3),
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.primaryGrStart,
                                    borderRadius: BorderRadius.circular(
                                      data.sr(999),
                                    ),
                                  ),
                                  child: Text(
                                    unreadCount.toString(),
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: data.sp(10).clamp(9.0, 10.0),
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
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
                        color: previewColor,
                        fontSize: data.sp(12).clamp(11.0, 12.0),
                        fontWeight: FontWeight.w500,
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
                    ? AppColors.darkBackground.withValues(alpha: 0.5)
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
