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
            await AppMessagePopup.show(
              context,
              message: error,
              isError: true,
            );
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
                          data.sx(20),
                          data.sy(16),
                          data.sx(20),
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
        height: data.sy(40).clamp(38.0, 42.0),
        padding: EdgeInsets.symmetric(horizontal: data.sx(12)),
        decoration: BoxDecoration(
          color: isDark
              ? AppColors.darkSurfaceElevated
              : const Color(0xFFF8F8F8),
          borderRadius: BorderRadius.circular(data.sr(24)),
          border: Border.all(
            color: isDark ? AppColors.darkBorder : const Color(0xFFE6E6E6),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _messageController,
                onSubmitted: (_) => _send(context),
                style: TextStyle(
                  color: isDark ? AppColors.darkText : const Color(0xFF646464),
                  fontSize: data.sp(11).clamp(10.0, 12.0),
                  fontWeight: FontWeight.w500,
                ),
                decoration: InputDecoration(
                  isDense: true,
                  border: InputBorder.none,
                  hintText: 'Write your message',
                  hintStyle: TextStyle(
                    color: isDark
                        ? AppColors.darkMutedText
                        : const Color(0xFF797C7B),
                    fontSize: data.sp(10).clamp(10.0, 11.0),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
            ValueListenableBuilder<bool>(
              valueListenable: _hasInputNotifier,
              builder: (context, hasInput, _) {
                return IconButton(
                  onPressed: hasInput && !sending ? () => _send(context) : null,
                  icon: sending
                      ? SizedBox(
                          width: data.sr(18),
                          height: data.sr(18),
                          child: const CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(
                          Icons.send_outlined,
                          color: hasInput
                              ? AppColors.primaryGrStart
                              : const Color(0xFF797C7B),
                          size: data.sr(20),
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
      width: double.infinity,
      padding: EdgeInsets.all(data.sx(16)),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(data.sr(18)),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : const Color(0xFFE2ECE6),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: data.sr(38),
                height: data.sr(38),
                decoration: const BoxDecoration(
                  gradient: AppColors.primaryGrGradient,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.support_agent_rounded,
                  color: Colors.white,
                ),
              ),
              SizedBox(width: data.sx(12)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Fabricator support',
                      style: TextStyle(
                        color: isDark ? AppColors.darkText : const Color(0xFF24352D),
                        fontSize: data.sp(15).clamp(14.0, 16.0),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: data.sy(2)),
                    Text(
                      'Chat with the Get Estimates CX team about verification, bids, or account issues.',
                      style: TextStyle(
                        color: isDark
                            ? AppColors.darkMutedText
                            : const Color(0xFF66746D),
                        fontSize: data.sp(11).clamp(10.0, 12.0),
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
            ],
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
                      color: isDark
                          ? AppColors.darkSurface
                          : const Color(0xFFF5FAF7),
                      borderRadius: BorderRadius.circular(data.sr(999)),
                      border: Border.all(
                        color: isDark
                            ? AppColors.darkBorder
                            : const Color(0xFFD6E7DD),
                      ),
                    ),
                    child: Text(
                      prompt,
                      style: TextStyle(
                        color: isDark
                            ? AppColors.darkText
                            : const Color(0xFF355344),
                        fontSize: data.sp(11).clamp(10.0, 11.0),
                        fontWeight: FontWeight.w500,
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
        Expanded(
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
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: data.sx(12),
                  vertical: data.sy(10),
                ),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkSurface : Colors.white,
                  border: Border.all(color: AppColors.primaryGrStart),
                  borderRadius: BorderRadius.only(
                    topRight: Radius.circular(data.sr(20)),
                    bottomLeft: Radius.circular(data.sr(20)),
                    bottomRight: Radius.circular(data.sr(20)),
                  ),
                ),
                child: Text(
                  message,
                  style: TextStyle(
                    color: isDark
                        ? AppColors.darkText
                        : const Color(0xFF646464),
                    fontSize: data.sp(12).clamp(11.0, 12.0),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              if (time.isNotEmpty) ...[
                SizedBox(height: data.sy(6)),
                Padding(
                  padding: EdgeInsets.only(left: data.sx(90)),
                  child: Text(
                    time,
                    style: TextStyle(
                      color: isDark
                          ? AppColors.darkMutedText
                          : const Color(0xFF797C7B),
                      fontSize: data.sp(10).clamp(9.0, 10.0),
                      fontWeight: FontWeight.w500,
                    ),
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
          Container(
            constraints: BoxConstraints(maxWidth: data.width * 0.72),
            padding: EdgeInsets.symmetric(
              horizontal: data.sx(12),
              vertical: data.sy(10),
            ),
            decoration: BoxDecoration(
              gradient: AppColors.primaryGrGradient,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(data.sr(20)),
                bottomLeft: Radius.circular(data.sr(20)),
                bottomRight: Radius.circular(data.sr(20)),
              ),
            ),
            child: Text(
              text,
              style: TextStyle(
                color: Colors.white,
                fontSize: data.sp(12).clamp(11.0, 12.0),
                fontWeight: FontWeight.w500,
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
          child: Container(
            width: data.sr(36).clamp(34.0, 38.0),
            height: data.sr(36).clamp(34.0, 38.0),
            alignment: Alignment.center,
            child: Icon(
              Icons.arrow_back_ios_new_rounded,
              color: isDark ? AppColors.darkText : const Color(0xFF323232),
              size: data.sr(16),
            ),
          ),
        ),
        Container(
          width: data.sr(40).clamp(36.0, 42.0),
          height: data.sr(40).clamp(36.0, 42.0),
          decoration: BoxDecoration(
            border: Border.all(
              color: isDark ? AppColors.darkBorder : const Color(0xFF4A5565),
            ),
            shape: BoxShape.circle,
          ),
          child: Icon(
            headerIcon,
            color: AppColors.primaryGrStart,
            size: data.sr(20).clamp(18.0, 20.0),
          ),
        ),
        SizedBox(width: data.sx(12)),
        Text(
          title,
          style: TextStyle(
            color: isDark ? AppColors.darkText : const Color(0xFF4A5565),
            fontSize: data.sp(24).clamp(18.0, 24.0),
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    ),
  );
}
