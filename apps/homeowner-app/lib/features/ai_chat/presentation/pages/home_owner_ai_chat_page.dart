import 'dart:async';

import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/ai_chat/application/usecases/send_ai_chat_message_usecase.dart';
import 'package:app/features/ai_chat/data/repositories/ai_chat_repository_impl.dart';
import 'package:app/features/ai_chat/data/services/home_owner_ai_chat_client.dart';
import 'package:app/features/ai_chat/domain/entities/ai_chat_message.dart';
import 'package:app/features/ai_chat/domain/repositories/ai_chat_repository.dart';
import 'package:app/features/ai_chat/presentation/cubit/ai_chat_cubit.dart';
import 'package:app/features/auth/application/use_cases/homeowner_auth_session_use_case.dart';
import 'package:app/features/messaging/application/use_cases/share_support_ai_exchange_use_case.dart';
import 'package:app/features/messaging/application/use_cases/open_support_whatsapp_handoff_use_case.dart';
import 'package:app/features/shell/presentation/widgets/home_owner_bottom_nav.dart';
import 'package:app/shared/presentation/responsive_page.dart';
import 'package:app/shared/widgets/home_owner_back_title_header_row.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';

class HomeOwnerAiChatPage extends StatefulWidget {
  const HomeOwnerAiChatPage({super.key});

  @override
  State<HomeOwnerAiChatPage> createState() => _HomeOwnerAiChatPageState();
}

class _HomeOwnerAiChatPageState extends State<HomeOwnerAiChatPage> {
  static const _designWidth = 375.0;
  static const _designHeight = 812.0;
  static const _suggestions = <String>[
    'Design guidance',
    'Interior designing',
    'House maps',
    'Talk to Support Team',
  ];

  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  late final AiChatRepository _repository;
  late final AiChatCubit _cubit;
  final _shareSupportExchange = ShareSupportAiExchangeUseCase();
  final _openSupportHandoff = OpenSupportWhatsAppHandoffUseCase();
  bool _openingSupport = false;

  String _sessionIdFor(String userId) {
    final safe = userId.replaceAll(RegExp(r'[^A-Za-z0-9-]'), '').toUpperCase();
    return safe.isEmpty ? '' : 'GE-CHAT-HO-$safe';
  }

  @override
  void initState() {
    super.initState();
    final authenticatedUser =
        HomeownerAuthSessionUseCase.instance.authenticatedUser;
    final chatSessionId = _sessionIdFor(authenticatedUser?.uid ?? '');
    _repository = AiChatRepositoryImpl(
      HomeOwnerAiChatClient(
        sessionId: chatSessionId,
        userProfile: authenticatedUser == null
            ? null
            : HomeOwnerAiChatUserProfile(
                fullName: authenticatedUser.displayName ?? '',
                whatsappNumber: authenticatedUser.phoneNumber ?? '',
              ),
      ),
    );
    _cubit = AiChatCubit(
      SendAiChatMessageUseCase(_repository),
      _repository,
      welcome: homeOwnerAiChatWelcomeMessage,
      sessionId: chatSessionId,
    );
    final homeownerId = authenticatedUser?.uid ?? '';
    unawaited(_cubit.restoreHistory(homeownerId));
  }

  @override
  void dispose() {
    _cubit.close();
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _submitMessage([String? seeded]) async {
    final text = (seeded ?? _controller.text).trim();
    if (text.isEmpty || _cubit.state.loading) return;
    if (seeded == null) {
      _controller.clear();
    }
    _scrollToBottom();
    await _cubit.submitMessage(text);
    final homeownerId =
        HomeownerAuthSessionUseCase.instance.authenticatedUser?.uid ?? '';
    final assistant = _cubit.state.messages.isEmpty
        ? null
        : _cubit.state.messages.last;
    final assistantMessage = assistant?.content.trim() ?? '';
    if (homeownerId.isNotEmpty && assistantMessage.isNotEmpty) {
      try {
        await _shareSupportExchange(
          homeownerId: homeownerId,
          userMessage: text,
          assistantMessage: assistantMessage,
          responseKind: assistant?.responseKind ?? '',
          responseTitle: assistant?.title ?? '',
          responseSubtitle: assistant?.subtitle ?? '',
          responseItems: assistant?.items ?? const <String>[],
          responseActions:
              assistant?.actions
                  .map(
                    (action) => <String, String>{
                      'id': action.id,
                      'label': action.label,
                      'type': action.type,
                      'value': action.value,
                    },
                  )
                  .toList(growable: false) ??
              const <Map<String, String>>[],
          chatId: assistant?.chatId ?? '',
          ticketId: assistant?.ticketId ?? '',
          responseMode: assistant?.mode ?? '',
        );
      } catch (_) {
        // Chat remains usable if transcript sync is temporarily unavailable.
      }
    }
    if (mounted) {
      _scrollToBottom();
    }
  }

  Future<void> _handleAction(AiChatAction action) async {
    if (action.type == 'connect_support') {
      await _openHumanSupport();
      return;
    }
    await _submitMessage(action.value.isEmpty ? action.label : action.value);
  }

  Future<void> _openHumanSupport() async {
    if (_openingSupport) return;
    setState(() => _openingSupport = true);
    final user = HomeownerAuthSessionUseCase.instance.authenticatedUser;
    final activeReply = _cubit.state.messages.reversed.firstWhere(
      (message) => message.role == 'assistant',
      orElse: () => const AiChatMessage(role: 'assistant', content: ''),
    );
    try {
      await _openSupportHandoff(
        homeownerId: user?.uid,
        customerName: user?.displayName ?? 'Get Estimates homeowner',
        chatId: activeReply.chatId,
        ticketId: activeReply.ticketId,
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'WhatsApp could not be opened. Please make sure it is installed and try again.',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _openingSupport = false);
      }
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ResponsivePage(
      designWidth: _designWidth,
      designHeight: _designHeight,
      backgroundColor: isDark
          ? AppColors.darkBackground
          : const Color(0xFFF0F5F3),
      statusBarForegroundColor: isDark ? Colors.white : Colors.black,
      resizeToAvoidBottomInset: true,
      builder: (context, data) {
        final bottomInset = data.keyboardBottomInset > 0.5
            ? data.sy(10)
            : data.homeOwnerShellNavOverlayHeight(context) + data.sy(10);
        return BlocBuilder<AiChatCubit, AiChatState>(
          bloc: _cubit,
          builder: (context, state) {
            return Stack(
              fit: StackFit.expand,
              children: [
                Column(
                  children: [
                    SizedBox(height: data.sy(54)),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: data.sx(16)),
                      child: HomeOwnerBackTitleHeaderRow(
                        data: data,
                        title: 'Support',
                        foregroundColor: isDark
                            ? AppColors.darkText
                            : Colors.black,
                        onBack: () => Navigator.of(context).maybePop(),
                      ),
                    ),
                    SizedBox(height: data.sy(10)),
                    Expanded(
                      child: ListView(
                        controller: _scrollController,
                        padding: EdgeInsets.fromLTRB(
                          data.sx(16),
                          data.sy(8),
                          data.sx(16),
                          data.sy(16),
                        ),
                        children: [
                          Container(
                            padding: EdgeInsets.all(data.sr(16)),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? AppColors.darkSurface
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(data.sr(18)),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x10000000),
                                  blurRadius: 12,
                                  offset: Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: data.sr(42),
                                  height: data.sr(42),
                                  decoration: const BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: AppColors.primaryGrGradient,
                                  ),
                                  child: const Icon(
                                    Icons.support_agent_rounded,
                                    color: Colors.white,
                                  ),
                                ),
                                SizedBox(width: data.sx(12)),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Esti',
                                        style: TextStyle(
                                          color: isDark
                                              ? AppColors.darkText
                                              : const Color(0xFF111827),
                                          fontWeight: FontWeight.w700,
                                          fontSize: data
                                              .sp(18)
                                              .clamp(16.0, 18.0),
                                        ),
                                      ),
                                      SizedBox(height: data.sy(4)),
                                      Text(
                                        'AI guidance, human-confirmed prices',
                                        style: TextStyle(
                                          color: isDark
                                              ? AppColors.darkMutedText
                                              : const Color(0xFF6B7280),
                                          fontSize: data
                                              .sp(13)
                                              .clamp(12.0, 13.0),
                                          height: 1.45,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(height: data.sy(12)),
                          ...state.messages.map((message) {
                            final isUser = message.role == 'user';
                            return Padding(
                              padding: EdgeInsets.only(bottom: data.sy(10)),
                              child: Align(
                                alignment: isUser
                                    ? Alignment.centerRight
                                    : Alignment.centerLeft,
                                child: Container(
                                  constraints: BoxConstraints(
                                    maxWidth:
                                        data.width * (isUser ? 0.78 : 0.92),
                                  ),
                                  padding: EdgeInsets.symmetric(
                                    horizontal: data.sx(14),
                                    vertical: data.sy(11),
                                  ),
                                  decoration: BoxDecoration(
                                    color: isUser
                                        ? AppColors.primaryGrStart
                                        : (isDark
                                              ? AppColors.darkSurface
                                              : Colors.white),
                                    borderRadius: BorderRadius.circular(
                                      data.sr(18),
                                    ),
                                    boxShadow: isUser
                                        ? const []
                                        : const [
                                            BoxShadow(
                                              color: Color(0x0F000000),
                                              blurRadius: 10,
                                              offset: Offset(0, 3),
                                            ),
                                          ],
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      _ChatMessageText(
                                        content: message.content,
                                        color: isUser
                                            ? Colors.white
                                            : (isDark
                                                  ? AppColors.darkText
                                                  : const Color(0xFF111827)),
                                        fontSize: data.sp(14).clamp(13.0, 14.0),
                                      ),
                                      if (!isUser &&
                                          (message.title.isNotEmpty ||
                                              message.items.isNotEmpty ||
                                              message.actions.isNotEmpty)) ...[
                                        SizedBox(height: data.sy(10)),
                                        _HomeOwnerResponseCard(
                                          data: data,
                                          message: message,
                                          isDark: isDark,
                                          loading: state.loading,
                                          onAction: _handleAction,
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }),
                          if (state.loading)
                            Padding(
                              padding: EdgeInsets.only(bottom: data.sy(10)),
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: data.sx(14),
                                    vertical: data.sy(11),
                                  ),
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? AppColors.darkSurface
                                        : Colors.white,
                                    borderRadius: BorderRadius.circular(
                                      data.sr(18),
                                    ),
                                  ),
                                  child: Text(
                                    'Typing…',
                                    style: TextStyle(
                                      color: isDark
                                          ? AppColors.darkMutedText
                                          : const Color(0xFF6B7280),
                                      fontSize: data.sp(14).clamp(13.0, 14.0),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          if (state.messages.length == 1 && !state.loading)
                            Wrap(
                              spacing: data.sx(8),
                              runSpacing: data.sy(8),
                              children: [
                                for (final suggestion in _suggestions)
                                  InkWell(
                                    onTap: () =>
                                        suggestion == 'Talk to Support Team'
                                        ? _openHumanSupport()
                                        : _submitMessage(suggestion),
                                    borderRadius: BorderRadius.circular(
                                      data.sr(18),
                                    ),
                                    child: Container(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: data.sx(12),
                                        vertical: data.sy(8),
                                      ),
                                      decoration: BoxDecoration(
                                        color: isDark
                                            ? AppColors.darkSurface
                                            : const Color(0xDFFFFFFF),
                                        borderRadius: BorderRadius.circular(
                                          data.sr(18),
                                        ),
                                        border: Border.all(
                                          color: const Color(0x29174D3A),
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          if (suggestion ==
                                              'Talk to Support Team') ...[
                                            SvgPicture.asset(
                                              'assets/images/whatsapp_otp.svg',
                                              width: data.sr(16),
                                              height: data.sr(16),
                                              colorFilter:
                                                  const ColorFilter.mode(
                                                    Color(0xFF174D3A),
                                                    BlendMode.srcIn,
                                                  ),
                                            ),
                                            SizedBox(width: data.sx(6)),
                                          ],
                                          Text(
                                            suggestion,
                                            style: TextStyle(
                                              color: isDark
                                                  ? AppColors.darkText
                                                  : const Color(0xFF174D3A),
                                              fontSize: data
                                                  .sp(13)
                                                  .clamp(12.0, 13.0),
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          if (state.messages.length > 1 && !state.loading) ...[
                            SizedBox(height: data.sy(4)),
                            Material(
                              color: Colors.transparent,
                              child: InkWell(
                                onTap: _openingSupport
                                    ? null
                                    : _openHumanSupport,
                                borderRadius: BorderRadius.circular(
                                  data.sr(16),
                                ),
                                child: Ink(
                                  width: double.infinity,
                                  padding: EdgeInsets.symmetric(
                                    horizontal: data.sx(14),
                                    vertical: data.sy(12),
                                  ),
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? const Color(0xFF173F32)
                                        : const Color(0xFFEAF7F0),
                                    borderRadius: BorderRadius.circular(
                                      data.sr(16),
                                    ),
                                    border: Border.all(
                                      color: const Color(0xFF25A862),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: data.sr(38),
                                        height: data.sr(38),
                                        decoration: const BoxDecoration(
                                          color: Color(0xFF25A862),
                                          shape: BoxShape.circle,
                                        ),
                                        child: _openingSupport
                                            ? const Padding(
                                                padding: EdgeInsets.all(10),
                                                child:
                                                    CircularProgressIndicator(
                                                      strokeWidth: 2,
                                                      color: Colors.white,
                                                    ),
                                              )
                                            : Padding(
                                                padding: EdgeInsets.all(
                                                  data.sr(8),
                                                ),
                                                child: SvgPicture.asset(
                                                  'assets/images/whatsapp_otp.svg',
                                                  colorFilter:
                                                      const ColorFilter.mode(
                                                        Colors.white,
                                                        BlendMode.srcIn,
                                                      ),
                                                ),
                                              ),
                                      ),
                                      SizedBox(width: data.sx(12)),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'Need a human expert?',
                                              style: TextStyle(
                                                color: isDark
                                                    ? AppColors.darkText
                                                    : const Color(0xFF174D3A),
                                                fontSize: data
                                                    .sp(14)
                                                    .clamp(13.0, 14.0),
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                            SizedBox(height: data.sy(2)),
                                            Text(
                                              'Talk to our Support Team on WhatsApp',
                                              style: TextStyle(
                                                color: isDark
                                                    ? AppColors.darkMutedText
                                                    : const Color(0xFF527064),
                                                fontSize: data
                                                    .sp(12)
                                                    .clamp(11.0, 12.0),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Icon(
                                        Icons.arrow_forward_rounded,
                                        color: const Color(0xFF25A862),
                                        size: data.sr(18),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                          if (state.error.isNotEmpty)
                            Padding(
                              padding: EdgeInsets.only(top: data.sy(8)),
                              child: Text(
                                state.error,
                                style: TextStyle(
                                  color: const Color(0xFFB42318),
                                  fontSize: data.sp(12).clamp(11.0, 12.0),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    SafeArea(
                      top: false,
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          data.sx(16),
                          data.sy(8),
                          data.sx(16),
                          bottomInset + data.sy(10),
                        ),
                        child: Container(
                          padding: EdgeInsets.fromLTRB(
                            data.sx(12),
                            data.sy(8),
                            data.sx(8),
                            data.sy(8),
                          ),
                          decoration: BoxDecoration(
                            color: isDark
                                ? AppColors.darkSurface
                                : Colors.white,
                            borderRadius: BorderRadius.circular(data.sr(20)),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _controller,
                                  minLines: 1,
                                  maxLines: 4,
                                  textInputAction: TextInputAction.send,
                                  onSubmitted: (_) => _submitMessage(),
                                  decoration: InputDecoration(
                                    border: InputBorder.none,
                                    isDense: true,
                                    hintText:
                                        'Please describe the issue you’re facing with your project...',
                                    hintStyle: TextStyle(
                                      color: isDark
                                          ? AppColors.darkMutedText
                                          : const Color(0xFF9CA3AF),
                                      fontSize: data.sp(14).clamp(13.0, 14.0),
                                    ),
                                  ),
                                  style: TextStyle(
                                    color: isDark
                                        ? AppColors.darkText
                                        : const Color(0xFF111827),
                                    fontSize: data.sp(14).clamp(13.0, 14.0),
                                  ),
                                ),
                              ),
                              SizedBox(width: data.sx(8)),
                              InkWell(
                                onTap: state.loading ? null : _submitMessage,
                                borderRadius: BorderRadius.circular(
                                  data.sr(18),
                                ),
                                child: Container(
                                  width: data.sr(38).clamp(36.0, 40.0),
                                  height: data.sr(38).clamp(36.0, 40.0),
                                  decoration: BoxDecoration(
                                    gradient: state.loading
                                        ? null
                                        : AppColors.primaryGrGradient,
                                    color: state.loading
                                        ? (isDark
                                              ? AppColors.darkSurfaceElevated
                                              : const Color(0xFFE5E7EB))
                                        : null,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.send_rounded,
                                    color: state.loading
                                        ? (isDark
                                              ? AppColors.darkMutedText
                                              : const Color(0xFF9CA3AF))
                                        : Colors.white,
                                    size: data.sr(18),
                                  ),
                                ),
                              ),
                            ],
                          ),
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
      },
    );
  }
}

class _ChatMessageText extends StatelessWidget {
  const _ChatMessageText({
    required this.content,
    required this.color,
    required this.fontSize,
  });

  final String content;
  final Color color;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final spans = <InlineSpan>[];
    final boldPattern = RegExp(r'\*\*([^*\n]+)\*\*');
    var cursor = 0;
    for (final match in boldPattern.allMatches(content)) {
      if (match.start > cursor) {
        spans.add(TextSpan(text: content.substring(cursor, match.start)));
      }
      spans.add(
        TextSpan(
          text: match.group(1),
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      );
      cursor = match.end;
    }
    if (cursor < content.length) {
      spans.add(TextSpan(text: content.substring(cursor)));
    }

    return Text.rich(
      TextSpan(
        style: TextStyle(color: color, fontSize: fontSize, height: 1.45),
        children: spans,
      ),
    );
  }
}

class _HomeOwnerResponseCard extends StatefulWidget {
  const _HomeOwnerResponseCard({
    required this.data,
    required this.message,
    required this.isDark,
    required this.loading,
    required this.onAction,
  });

  final ResponsivePageData data;
  final AiChatMessage message;
  final bool isDark;
  final bool loading;
  final Future<void> Function(AiChatAction action) onAction;

  @override
  State<_HomeOwnerResponseCard> createState() => _HomeOwnerResponseCardState();
}

class _HomeOwnerResponseCardState extends State<_HomeOwnerResponseCard> {
  int? _selectedRating;
  bool _submittingRating = false;
  bool _ratingSubmitted = false;

  Future<void> _submitRating(List<AiChatAction> ratingActions) async {
    final rating = _selectedRating;
    if (rating == null || _submittingRating || _ratingSubmitted) return;
    final action = ratingActions.firstWhere(
      (candidate) => candidate.id == 'rating_$rating',
      orElse: () => AiChatAction(
        id: 'rating_$rating',
        label: '$rating ${rating == 1 ? 'star' : 'stars'}',
        type: 'rating',
        value: 'Rate support $rating',
      ),
    );
    setState(() => _submittingRating = true);
    await widget.onAction(action);
    if (!mounted) return;
    setState(() {
      _submittingRating = false;
      _ratingSubmitted = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final message = widget.message;
    final isSupport = message.responseKind.contains('support');
    final ratingActions = message.actions
        .where((action) => action.type == 'rating')
        .toList(growable: false);
    final regularActions = message.actions
        .where((action) => action.type != 'rating')
        .toList(growable: false);
    final titleColor = widget.isDark
        ? AppColors.darkText
        : const Color(0xFF174D3A);
    final bodyColor = widget.isDark
        ? AppColors.darkMutedText
        : const Color(0xFF52645E);

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(data.sr(12)),
      decoration: BoxDecoration(
        color: widget.isDark
            ? (isSupport ? const Color(0xFF3B3420) : const Color(0xFF173F32))
            : (isSupport ? const Color(0xFFFFF8E8) : const Color(0xFFF3FAF7)),
        borderRadius: BorderRadius.circular(data.sr(14)),
        border: Border.all(
          color: isSupport ? const Color(0x80E5A72F) : const Color(0x33704D3A),
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x140E3025),
            blurRadius: 14,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  message.title.isEmpty ? 'Next step' : message.title,
                  style: TextStyle(
                    color: titleColor,
                    fontSize: data.sp(13).clamp(12.0, 13.0),
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (message.ticketId.isNotEmpty) ...[
                SizedBox(width: data.sx(8)),
                Text(
                  message.ticketId,
                  style: TextStyle(
                    color: bodyColor,
                    fontSize: data.sp(10).clamp(9.0, 10.0),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
          if (message.subtitle.isNotEmpty) ...[
            SizedBox(height: data.sy(5)),
            Text(
              message.subtitle,
              style: TextStyle(
                color: bodyColor,
                fontSize: data.sp(11).clamp(10.0, 11.0),
                height: 1.45,
              ),
            ),
          ],
          for (final item in message.items)
            Padding(
              padding: EdgeInsets.only(top: data.sy(6)),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: EdgeInsets.only(top: data.sy(2)),
                    child: Icon(
                      Icons.circle,
                      size: data.sr(5),
                      color: const Color(0xFF4F776D),
                    ),
                  ),
                  SizedBox(width: data.sx(7)),
                  Expanded(
                    child: Text(
                      item,
                      style: TextStyle(
                        color: bodyColor,
                        fontSize: data.sp(11).clamp(10.0, 11.0),
                        height: 1.45,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          if (ratingActions.isNotEmpty) ...[
            SizedBox(height: data.sy(10)),
            Row(
              children: [
                for (var rating = 1; rating <= 5; rating++)
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(
                        right: rating == 5 ? 0 : data.sx(6),
                      ),
                      child: Semantics(
                        button: true,
                        selected: _selectedRating == rating,
                        label: '$rating out of 5 stars',
                        child: InkWell(
                          onTap:
                              widget.loading ||
                                  _submittingRating ||
                                  _ratingSubmitted
                              ? null
                              : () => setState(() => _selectedRating = rating),
                          borderRadius: BorderRadius.circular(data.sr(11)),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            height: data.sy(40).clamp(38.0, 42.0),
                            decoration: BoxDecoration(
                              color: rating <= (_selectedRating ?? 0)
                                  ? const Color(0xFFD29E2D)
                                  : (widget.isDark
                                        ? AppColors.darkSurface
                                        : const Color(0xFFFFFCF4)),
                              borderRadius: BorderRadius.circular(data.sr(11)),
                              border: Border.all(
                                color: const Color(0xFFD29E2D),
                              ),
                            ),
                            alignment: Alignment.center,
                            child: Icon(
                              Icons.star_rounded,
                              color: rating <= (_selectedRating ?? 0)
                                  ? Colors.white
                                  : const Color(0xFFD29E2D),
                              size: data.sr(23),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            SizedBox(height: data.sy(9)),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed:
                    _selectedRating == null ||
                        widget.loading ||
                        _submittingRating ||
                        _ratingSubmitted
                    ? null
                    : () => _submitRating(ratingActions),
                style: ElevatedButton.styleFrom(
                  minimumSize: Size(0, data.sy(40).clamp(38.0, 42.0)),
                  backgroundColor: const Color(0xFF174D3A),
                  disabledBackgroundColor: const Color(0x18174D3A),
                  foregroundColor: Colors.white,
                  disabledForegroundColor: const Color(0x7A174D3A),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(data.sr(11)),
                  ),
                ),
                child: Text(
                  _submittingRating
                      ? 'Submitting...'
                      : _ratingSubmitted
                      ? 'Rating submitted'
                      : _selectedRating == null
                      ? 'Select a rating'
                      : 'Submit $_selectedRating star rating',
                  style: TextStyle(
                    fontSize: data.sp(12).clamp(11.0, 12.0),
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ],
          if (regularActions.isNotEmpty) ...[
            SizedBox(height: data.sy(10)),
            Wrap(
              spacing: data.sx(6),
              runSpacing: data.sy(6),
              children: regularActions
                  .map(
                    (action) => _ResponseActionButton(
                      data: data,
                      action: action,
                      enabled: !widget.loading,
                      onPressed: () => widget.onAction(action),
                    ),
                  )
                  .toList(growable: false),
            ),
          ],
        ],
      ),
    );
  }
}

class _ResponseActionButton extends StatelessWidget {
  const _ResponseActionButton({
    required this.data,
    required this.action,
    required this.enabled,
    required this.onPressed,
  });

  final ResponsivePageData data;
  final AiChatAction action;
  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final isWhatsApp = action.type == 'connect_support';
    final style = OutlinedButton.styleFrom(
      minimumSize: Size(0, data.sy(34).clamp(32.0, 36.0)),
      padding: EdgeInsets.symmetric(
        horizontal: data.sx(10),
        vertical: data.sy(6),
      ),
      visualDensity: VisualDensity.compact,
      foregroundColor: const Color(0xFF174D3A),
      backgroundColor: Colors.white.withValues(alpha: 0.72),
      side: const BorderSide(color: Color(0x40174D3A)),
      shape: const StadiumBorder(),
    );
    final label = Text(
      action.label,
      style: TextStyle(
        fontSize: data.sp(11).clamp(10.0, 11.0),
        fontWeight: FontWeight.w700,
      ),
    );
    if (!isWhatsApp) {
      return OutlinedButton(
        onPressed: enabled ? onPressed : null,
        style: style,
        child: label,
      );
    }
    return OutlinedButton.icon(
      onPressed: enabled ? onPressed : null,
      style: style,
      icon: SvgPicture.asset(
        'assets/images/whatsapp_otp.svg',
        width: data.sr(17),
        height: data.sr(17),
        colorFilter: const ColorFilter.mode(Color(0xFF174D3A), BlendMode.srcIn),
      ),
      label: label,
    );
  }
}
