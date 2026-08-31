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

  @override
  void initState() {
    super.initState();
    final authenticatedUser =
        HomeownerAuthSessionUseCase.instance.authenticatedUser;
    _repository = AiChatRepositoryImpl(
      HomeOwnerAiChatClient(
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
    if (homeownerId.isNotEmpty) {
      final safe = homeownerId
          .replaceAll(RegExp(r'[^A-Za-z0-9]'), '')
          .toUpperCase();
      final suffix = safe.length <= 8 ? safe : safe.substring(safe.length - 8);
      _cubit.attachSupportIdentity(
        chatId: 'homeowner_support_$homeownerId',
        ticketId: 'GE-TKT-HO-${suffix.isEmpty ? 'GUEST' : suffix}',
      );
    }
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
    try {
      await _openSupportHandoff(
        homeownerId: user?.uid,
        customerName: user?.displayName ?? 'Get Estimates homeowner',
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
                                        'Design Concierge',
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
                                    maxWidth: data.width * 0.78,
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
                                      Text(
                                        message.content,
                                        style: TextStyle(
                                          color: isUser
                                              ? Colors.white
                                              : (isDark
                                                    ? AppColors.darkText
                                                    : const Color(0xFF111827)),
                                          fontSize: data
                                              .sp(14)
                                              .clamp(13.0, 14.0),
                                          height: 1.45,
                                        ),
                                      ),
                                      if (!isUser &&
                                          (message.title.isNotEmpty ||
                                              message.items.isNotEmpty ||
                                              message.actions.isNotEmpty)) ...[
                                        SizedBox(height: data.sy(10)),
                                        Container(
                                          width: double.infinity,
                                          padding: EdgeInsets.all(data.sr(10)),
                                          decoration: BoxDecoration(
                                            color:
                                                message.responseKind.contains(
                                                  'support',
                                                )
                                                ? const Color(0xFFFFF7E3)
                                                : const Color(0xFFEAF5EF),
                                            borderRadius: BorderRadius.circular(
                                              data.sr(12),
                                            ),
                                            border: Border.all(
                                              color:
                                                  message.responseKind.contains(
                                                    'support',
                                                  )
                                                  ? const Color(0xFFE5A72F)
                                                  : const Color(0xFF80B59D),
                                            ),
                                          ),
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              if (message.title.isNotEmpty)
                                                Text(
                                                  message.title,
                                                  style: const TextStyle(
                                                    color: Color(0xFF174D3A),
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                              for (final item in message.items)
                                                Padding(
                                                  padding: EdgeInsets.only(
                                                    top: data.sy(5),
                                                  ),
                                                  child: Text(
                                                    '• $item',
                                                    style: TextStyle(
                                                      color: const Color(
                                                        0xFF425B51,
                                                      ),
                                                      fontSize: data
                                                          .sp(12)
                                                          .clamp(11.0, 12.0),
                                                      height: 1.35,
                                                    ),
                                                  ),
                                                ),
                                              if (message.ticketId.isNotEmpty)
                                                Padding(
                                                  padding: EdgeInsets.only(
                                                    top: data.sy(7),
                                                  ),
                                                  child: Text(
                                                    'Support ticket: ${message.ticketId}',
                                                    style: TextStyle(
                                                      color: const Color(
                                                        0xFF607069,
                                                      ),
                                                      fontSize: data
                                                          .sp(10)
                                                          .clamp(9.0, 10.0),
                                                      fontWeight:
                                                          FontWeight.w600,
                                                    ),
                                                  ),
                                                ),
                                              if (message
                                                  .actions
                                                  .isNotEmpty) ...[
                                                SizedBox(height: data.sy(8)),
                                                Wrap(
                                                  spacing: data.sx(6),
                                                  runSpacing: data.sy(6),
                                                  children: message.actions
                                                      .map((action) {
                                                        return OutlinedButton(
                                                          onPressed:
                                                              state.loading
                                                              ? null
                                                              : () =>
                                                                    _handleAction(
                                                                      action,
                                                                    ),
                                                          style: OutlinedButton.styleFrom(
                                                            visualDensity:
                                                                VisualDensity
                                                                    .compact,
                                                            foregroundColor:
                                                                const Color(
                                                                  0xFF174D3A,
                                                                ),
                                                            side:
                                                                const BorderSide(
                                                                  color: Color(
                                                                    0xFF80B59D,
                                                                  ),
                                                                ),
                                                            shape:
                                                                const StadiumBorder(),
                                                          ),
                                                          child: Text(
                                                            action.label,
                                                          ),
                                                        );
                                                      })
                                                      .toList(growable: false),
                                                ),
                                              ],
                                            ],
                                          ),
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
                                            : Colors.white,
                                        borderRadius: BorderRadius.circular(
                                          data.sr(18),
                                        ),
                                      ),
                                      child: Text(
                                        suggestion,
                                        style: TextStyle(
                                          color: isDark
                                              ? AppColors.darkText
                                              : const Color(0xFF111827),
                                          fontSize: data
                                              .sp(13)
                                              .clamp(12.0, 13.0),
                                          fontWeight: FontWeight.w500,
                                        ),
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
                                            : const Icon(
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
                                        Icons.open_in_new_rounded,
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
