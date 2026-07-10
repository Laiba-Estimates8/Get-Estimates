import 'dart:async';

import 'package:app/core/di/injector.dart';
import 'package:app/core/navigation/route_args.dart';
import 'package:app/core/router/app_router.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/messaging/domain/entities/messaging_models.dart';
import 'package:app/features/messaging/presentation/cubit/live_chat_cubit.dart';
import 'package:app/shared/widgets/app_message_popup.dart';
import 'package:app/shared/widgets/responsive_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

class FabricatorLiveChatPage extends StatefulWidget {
  const FabricatorLiveChatPage({super.key});

  @override
  State<FabricatorLiveChatPage> createState() => _FabricatorLiveChatPageState();
}

class _FabricatorLiveChatPageState extends State<FabricatorLiveChatPage> {
  static const _designWidth = 375.0;
  static const _designHeight = 812.0;
  static const _starterPrompts = <String>[
    'My verification submission is stuck.',
    'I need help with fabricator bids.',
    'How do I update my business profile?',
    'My support messages are not loading.',
  ];

  late final TextEditingController _messageController;
  late final ValueNotifier<bool> _hasInputNotifier;

  String _chatTitle = 'Support';
  String? _popRoute;

  @override
  void initState() {
    super.initState();
    _messageController = TextEditingController();
    _hasInputNotifier = ValueNotifier<bool>(false);
    _messageController.addListener(_onMessageChanged);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final routeArgs = RouteArgs.fromContext(context);
    final routeTitle = RouteArgs.string(routeArgs, 'title')?.trim();
    final routePop = RouteArgs.string(
      routeArgs,
      AppRouter.fabricatorPopRouteKey,
    )?.trim();
    if (routeTitle != null && routeTitle.isNotEmpty) {
      _chatTitle = routeTitle;
    }
    if (routePop != null && routePop.isNotEmpty) {
      _popRoute = routePop;
    }
  }

  void _onMessageChanged() {
    final hasInput = _messageController.text.trim().isNotEmpty;
    if (_hasInputNotifier.value != hasInput) {
      _hasInputNotifier.value = hasInput;
    }
  }

  @override
  void dispose() {
    _messageController.removeListener(_onMessageChanged);
    _messageController.dispose();
    _hasInputNotifier.dispose();
    super.dispose();
  }

  Future<void> _send(BuildContext context) async {
    final text = _messageController.text.trim();
    if (text.isEmpty) {
      return;
    }
    _messageController.clear();
    _hasInputNotifier.value = false;
    await context.read<LiveChatCubit>().send(text);
  }

  void _prefillMessage(String text) {
    _messageController
      ..text = text
      ..selection = TextSelection.collapsed(offset: text.length);
    _hasInputNotifier.value = text.trim().isNotEmpty;
  }

  String _timeLabel(DateTime? createdAt) {
    if (createdAt == null) return '';
    return DateFormat.jm().format(createdAt.toLocal());
  }

  @override
  Widget build(BuildContext context) {
    final headerIcon = Icons.support_agent_rounded;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final background = isDark
        ? AppColors.darkBackground
        : const Color(0xFFF0F5F3);
    final mutedText = isDark
        ? AppColors.darkMutedText
        : const Color(0xFF797C7B);

    return BlocProvider(
      create: (_) => getIt<LiveChatCubit>()..start(),
      child: BlocListener<LiveChatCubit, LiveChatState>(
        listener: (context, state) async {
          final error = state.error;
          if (error != null && error.isNotEmpty) {
            await AppMessagePopup.show(context, message: error, isError: true);
          }
        },
        child: ResponsivePage(
          designWidth: _designWidth,
          designHeight: _designHeight,
          backgroundColor: background,
          statusBarForegroundColor: isDark ? Colors.white : Colors.black,
          builder: (context, data) {
            return BlocBuilder<LiveChatCubit, LiveChatState>(
              builder: (context, state) {
                final snapshot = state.snapshot;
                final contentWidth = (data.width * 0.92).clamp(320.0, 860.0);
                final horizontalInset = ((data.width - contentWidth) / 2).clamp(
                  16.0,
                  72.0,
                );
                if (state.loading && snapshot.messages.isEmpty) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.availability ==
                    MessagingAvailability.requiresSignIn) {
                  return _buildLiveChatAccessGate(
                    context: context,
                    data: data,
                    headerTitle: _chatTitle,
                    title: 'Sign in to contact support.',
                    messageColor: mutedText,
                    headerIcon: headerIcon,
                    popRoute: _popRoute,
                  );
                }
                if (snapshot.availability == MessagingAvailability.forbidden) {
                  return _buildLiveChatAccessGate(
                    context: context,
                    data: data,
                    headerTitle: _chatTitle,
                    title:
                        'This support chat is available for Fabricator accounts only.',
                    messageColor: mutedText,
                    headerIcon: headerIcon,
                    popRoute: _popRoute,
                  );
                }

                return Column(
                  children: [
                    _buildHeader(context, data, _chatTitle, headerIcon),
                    Expanded(
                      child: ListView(
                        padding: EdgeInsets.fromLTRB(
                          horizontalInset,
                          data.sy(16),
                          horizontalInset,
                          data.sy(12),
                        ),
                        children: [
                          _buildIntroCard(context, data),
                          SizedBox(height: data.sy(14)),
                          if (snapshot.messages.isEmpty) ...[
                            _buildStarterPrompts(data),
                            SizedBox(height: data.sy(8)),
                          ],
                          for (final message in snapshot.messages)
                            Padding(
                              padding: EdgeInsets.only(bottom: data.sy(16)),
                              child: message.senderId == snapshot.currentUserId
                                  ? _rightBubble(
                                      data,
                                      message.text,
                                      _timeLabel(message.createdAt),
                                    )
                                  : _leftSupportBubble(
                                      context,
                                      data,
                                      message: message.text,
                                      time: _timeLabel(message.createdAt),
                                    ),
                            ),
                          if (state.sending)
                            Padding(
                              padding: EdgeInsets.only(bottom: data.sy(16)),
                              child: _typingBubble(context, data),
                            ),
                        ],
                      ),
                    ),
                    _buildComposer(context, data, state.sending),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeader(
    BuildContext context,
    ResponsivePageData data,
    String title,
    IconData headerIcon,
  ) {
    return _buildLiveChatHeader(
      context: context,
      data: data,
      title: title,
      headerIcon: headerIcon,
      popRoute: _popRoute,
    );
  }

  Widget _buildComposer(
    BuildContext context,
    ResponsivePageData data,
    bool sending,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        data.sx(20),
        data.sy(14),
        data.sx(20),
        data.bottomOffset + data.sy(12),
      ),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        boxShadow: const [
          BoxShadow(
            color: Color(0x1A224630),
            blurRadius: 8,
            offset: Offset(0, -3),
          ),
        ],
      ),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: data.sx(12),
          vertical: data.sy(6),
        ),
        decoration: BoxDecoration(
          color: isDark
              ? AppColors.darkSurfaceElevated
              : const Color(0xFFF8F8F8),
          borderRadius: BorderRadius.circular(data.sr(26)),
          border: Border.all(
            color: isDark ? AppColors.darkBorder : const Color(0xFFE6E6E6),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _messageController,
                minLines: 1,
                maxLines: 4,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _send(context),
                style: TextStyle(
                  color: isDark ? AppColors.darkText : const Color(0xFF646464),
                  fontSize: data.sp(13).clamp(12.0, 13.0),
                  fontWeight: FontWeight.w500,
                  height: 1.35,
                ),
                decoration: InputDecoration(
                  isDense: true,
                  border: InputBorder.none,
                  hintText: 'Ask about verification, bids, or support',
                  hintStyle: TextStyle(
                    color: isDark
                        ? AppColors.darkMutedText
                        : const Color(0xFF797C7B),
                    fontSize: data.sp(12).clamp(11.0, 12.0),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
            SizedBox(width: data.sx(8)),
            ValueListenableBuilder<bool>(
              valueListenable: _hasInputNotifier,
              builder: (context, hasInput, _) {
                return InkWell(
                  onTap: hasInput && !sending ? () => _send(context) : null,
                  borderRadius: BorderRadius.circular(data.sr(999)),
                  child: Container(
                    width: data.sr(38).clamp(36.0, 40.0),
                    height: data.sr(38).clamp(36.0, 40.0),
                    decoration: BoxDecoration(
                      gradient: hasInput && !sending
                          ? AppColors.primaryGrGradient
                          : null,
                      color: hasInput && !sending
                          ? null
                          : (isDark
                                ? AppColors.darkSurface
                                : const Color(0xFFE5E7EB)),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: sending
                          ? SizedBox(
                              width: data.sr(18),
                              height: data.sr(18),
                              child: const CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Icon(
                              Icons.send_rounded,
                              color: hasInput
                                  ? Colors.white
                                  : (isDark
                                        ? AppColors.darkMutedText
                                        : const Color(0xFF9CA3AF)),
                              size: data.sr(18),
                            ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildIntroCard(BuildContext context, ResponsivePageData data) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: EdgeInsets.all(data.sr(16)),
      decoration: BoxDecoration(
        gradient: isDark
            ? null
            : const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFF9FCFA), Color(0xFFEAF4EF)],
              ),
        color: isDark ? AppColors.darkSurface : null,
        borderRadius: BorderRadius.circular(data.sr(22)),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : const Color(0xFFD8E7DE),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: data.sx(10),
              vertical: data.sy(6),
            ),
            decoration: BoxDecoration(
              color: isDark
                  ? AppColors.darkSurfaceElevated
                  : const Color(0xFFDDEDE3),
              borderRadius: BorderRadius.circular(data.sr(999)),
            ),
            child: Text(
              'Fabricator Support',
              style: TextStyle(
                color: isDark ? AppColors.darkText : const Color(0xFF2A5B45),
                fontSize: data.sp(11).clamp(10.0, 11.0),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          SizedBox(height: data.sy(10)),
          Text(
            'Get help with verification, bid chats, account issues, and project follow-ups.',
            style: TextStyle(
              color: isDark ? AppColors.darkText : const Color(0xFF1E2D27),
              fontSize: data.sp(15).clamp(14.0, 15.0),
              fontWeight: FontWeight.w700,
              height: 1.3,
            ),
          ),
          SizedBox(height: data.sy(6)),
          Text(
            'The CX team can help with approval status, support messages, project communication, and account updates.',
            style: TextStyle(
              color: isDark ? AppColors.darkMutedText : const Color(0xFF5F6F68),
              fontSize: data.sp(12).clamp(11.0, 12.0),
              fontWeight: FontWeight.w500,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStarterPrompts(ResponsivePageData data) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Start with a quick prompt',
          style: TextStyle(
            color: isDark ? AppColors.darkMutedText : const Color(0xFF66746D),
            fontSize: data.sp(12).clamp(11.0, 12.0),
            fontWeight: FontWeight.w600,
          ),
        ),
        SizedBox(height: data.sy(10)),
        Wrap(
          spacing: data.sx(8),
          runSpacing: data.sy(8),
          children: _starterPrompts
              .map(
                (prompt) => InkWell(
                  onTap: () => _prefillMessage(prompt),
                  borderRadius: BorderRadius.circular(data.sr(999)),
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: data.sx(12),
                      vertical: data.sy(9),
                    ),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.darkSurface : Colors.white,
                      borderRadius: BorderRadius.circular(data.sr(999)),
                      border: Border.all(
                        color: isDark
                            ? AppColors.darkBorder
                            : const Color(0xFFD7E5DC),
                      ),
                    ),
                    child: Text(
                      prompt,
                      style: TextStyle(
                        color: isDark
                            ? AppColors.darkText
                            : const Color(0xFF274337),
                        fontSize: data.sp(12).clamp(11.0, 12.0),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              )
              .toList(growable: false),
        ),
      ],
    );
  }

  Widget _leftSupportBubble(
    BuildContext context,
    ResponsivePageData data, {
    required String message,
    required String time,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: data.sr(40),
          height: data.sr(40),
          decoration: BoxDecoration(
            border: Border.all(color: const Color(0xFF4C8F70)),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.support_agent_rounded,
            color: Color(0xFF4F9672),
          ),
        ),
        SizedBox(width: data.sx(10)),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Support',
                style: TextStyle(
                  color: isDark
                      ? AppColors.darkMutedText
                      : const Color(0xFF646464),
                  fontSize: data.sp(14).clamp(13.0, 14.0),
                  fontWeight: FontWeight.w500,
                ),
              ),
              SizedBox(height: data.sy(6)),
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: data.width * 0.72),
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: data.sx(14),
                    vertical: data.sy(12),
                  ),
                  decoration: BoxDecoration(
                    color: isDark
                        ? AppColors.darkSurface
                        : const Color(0xFFF8FCF9),
                    border: Border.all(color: const Color(0xFFA9D1BC)),
                    borderRadius: BorderRadius.only(
                      topRight: Radius.circular(data.sr(22)),
                      bottomLeft: Radius.circular(data.sr(22)),
                      bottomRight: Radius.circular(data.sr(22)),
                    ),
                  ),
                  child: Text(
                    message,
                    style: TextStyle(
                      color: isDark
                          ? AppColors.darkText
                          : const Color(0xFF32433B),
                      fontSize: data.sp(13).clamp(12.0, 13.0),
                      fontWeight: FontWeight.w500,
                      height: 1.5,
                    ),
                  ),
                ),
              ),
              if (time.isNotEmpty) ...[
                SizedBox(height: data.sy(6)),
                Text(
                  time,
                  style: TextStyle(
                    color: isDark
                        ? AppColors.darkMutedText
                        : const Color(0xFF797C7B),
                    fontSize: data.sp(10).clamp(9.0, 10.0),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _rightBubble(ResponsivePageData data, String text, String time) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Align(
      alignment: Alignment.centerRight,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: data.width * 0.7),
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: data.sx(14),
                vertical: data.sy(12),
              ),
              decoration: BoxDecoration(
                gradient: isDark ? null : AppColors.primaryGrGradient,
                color: isDark ? AppColors.darkSurfaceElevated : null,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(data.sr(22)),
                  bottomLeft: Radius.circular(data.sr(22)),
                  bottomRight: Radius.circular(data.sr(22)),
                ),
              ),
              child: Text(
                text,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: data.sp(13).clamp(12.0, 13.0),
                  fontWeight: FontWeight.w600,
                  height: 1.45,
                ),
              ),
            ),
          ),
          if (time.isNotEmpty) ...[
            SizedBox(height: data.sy(6)),
            Text(
              time,
              style: TextStyle(
                color: isDark
                    ? AppColors.darkMutedText
                    : const Color(0xFF797C7B),
                fontSize: data.sp(10).clamp(9.0, 10.0),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

Widget _buildLiveChatAccessGate({
  required BuildContext context,
  required ResponsivePageData data,
  required String headerTitle,
  required String title,
  required Color messageColor,
  required IconData headerIcon,
  String? popRoute,
}) {
  return Column(
    children: [
      _buildLiveChatHeader(
        context: context,
        data: data,
        title: headerTitle,
        headerIcon: headerIcon,
        popRoute: popRoute,
      ),
      Expanded(
        child: Center(
          child: Padding(
            padding: EdgeInsets.all(data.sx(24)),
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: messageColor,
                fontSize: data.sp(14).clamp(12.0, 14.0),
              ),
            ),
          ),
        ),
      ),
    ],
  );
}

Widget _buildLiveChatHeader({
  required BuildContext context,
  required ResponsivePageData data,
  required String title,
  required IconData headerIcon,
  String? popRoute,
}) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  return Container(
    width: double.infinity,
    padding: EdgeInsets.fromLTRB(
      data.sx(20),
      data.sy(59) + 3,
      data.sx(20),
      data.sy(10),
    ),
    decoration: BoxDecoration(
      color: isDark ? AppColors.darkSurface : Colors.white,
      boxShadow: const [
        BoxShadow(
          color: Color(0x1F000000),
          blurRadius: 12,
          offset: Offset(0, 4),
        ),
      ],
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        InkWell(
          onTap: () {
            if (context.canPop()) {
              context.pop();
              return;
            }
            context.goNamed(popRoute ?? AppRouter.fabricatorProfile);
          },
          borderRadius: BorderRadius.circular(data.sr(12)),
          child: SizedBox(
            width: data.sr(20),
            height: data.sr(20),
            child: Icon(
              Icons.arrow_back_rounded,
              color: isDark ? AppColors.darkText : const Color(0xFF323232),
              size: data.sr(20),
            ),
          ),
        ),
        SizedBox(width: data.sx(12)),
        Container(
          width: data.sr(44),
          height: data.sr(44),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0xFF4A5565)),
          ),
          child: Icon(
            headerIcon,
            color: AppColors.primaryGrStart,
            size: data.sr(24),
          ),
        ),
        SizedBox(width: data.sx(12)),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: isDark ? AppColors.darkText : const Color(0xFF23323A),
                  fontSize: data.sp(16).clamp(15.0, 16.0),
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(height: data.sy(2)),
              Text(
                'AI help for verification, bids, support, and account guidance',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: isDark
                      ? AppColors.darkMutedText
                      : const Color(0xFF6C7A74),
                  fontSize: data.sp(11).clamp(10.0, 11.0),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

Widget _typingBubble(BuildContext context, ResponsivePageData data) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  return Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Container(
        width: data.sr(40),
        height: data.sr(40),
        decoration: BoxDecoration(
          border: Border.all(color: const Color(0xFF4C8F70)),
          shape: BoxShape.circle,
        ),
        child: const Icon(
          Icons.support_agent_rounded,
          color: Color(0xFF4F9672),
        ),
      ),
      SizedBox(width: data.sx(10)),
      Container(
        padding: EdgeInsets.symmetric(
          horizontal: data.sx(14),
          vertical: data.sy(12),
        ),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurface : const Color(0xFFF8FCF9),
          borderRadius: BorderRadius.circular(data.sr(20)),
          border: Border.all(color: const Color(0xFFD7E5DC)),
        ),
        child: Text(
          'Sending your message…',
          style: TextStyle(
            color: isDark ? AppColors.darkMutedText : const Color(0xFF5F6F68),
            fontSize: data.sp(12).clamp(11.0, 12.0),
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    ],
  );
}
