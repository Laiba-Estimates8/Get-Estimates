import 'dart:convert';
import 'package:app/features/messaging/presentation/widgets/chat_product.dart';
import 'package:app/features/messaging/data/support/chat_photo_picker.dart';
import 'dart:typed_data';

import 'package:app/core/di/injector.dart';
import 'package:app/core/navigation/route_args.dart';
import 'package:app/core/result/result.dart';
import 'package:app/core/router/app_router.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/messaging/domain/repositories/public_lead_conversation.dart';
import '../cubit/public_lead_chat_cubit.dart';
import 'package:app/features/messaging/domain/entities/messaging_models.dart';
import 'package:app/shared/widgets/app_status_snackbar.dart';
import 'package:app/shared/widgets/firestore_image.dart';
import 'package:app/shared/widgets/responsive_page.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:go_router/go_router.dart';

class FabricatorPublicLeadChatPage extends StatefulWidget {
  const FabricatorPublicLeadChatPage({super.key});

  @override
  State<FabricatorPublicLeadChatPage> createState() =>
      _FabricatorPublicLeadChatPageState();
}

class _FabricatorPublicLeadChatPageState
    extends State<FabricatorPublicLeadChatPage> {
  static const _designWidth = 375.0;
  static const _designHeight = 812.0;
  static const _msgTypeImage = 'image';
  static const _imagePlaceholderText = 'Photo';

  late final PublicLeadConversation _repository;
  late final PublicLeadChatCubit _chat;
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  bool _parsed = false;
  bool _sending = false;
  String _threadId = '';
  String _peerTitle = 'Homeowner';
  String _avatarUrl = '';
  String? _popRoute;
  String? _lastMessageId;
  String? _firstMessageId;
  int _previousMessageCount = 0;
  int _draftRevision = 0;

  @override
  void initState() {
    super.initState();
    _repository = getIt<PublicLeadConversation>();
    _chat = getIt<PublicLeadChatCubit>();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_parsed) return;
    _parsed = true;
    final args = RouteArgs.fromContext(context);
    _threadId = RouteArgs.string(args, 'threadId') ?? '';
    _peerTitle = RouteArgs.string(args, 'peerTitle') ?? 'Homeowner';
    _avatarUrl = RouteArgs.string(args, 'avatarUrl') ?? '';
    _popRoute = RouteArgs.string(args, AppRouter.fabricatorPopRouteKey);
    _chat.open(_threadId);
  }

  @override
  void dispose() {
    _chat.close();
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  String _timeLabel(DateTime? value) {
    if (value == null) return '';
    return DateFormat.jm().format(value.toLocal());
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
    });
  }

  Future<void> _sendPhoto() async {
    if (_sending) return;
    setState(() => _sending = true);
    String? image;
    try {
      image = await pickChatPhoto();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('$error')));
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
    if (mounted && image != null) await _send(imageBase64: image);
  }

  Future<void> _send({String? imageBase64}) async {
    if (_sending) return;
    final text = imageBase64 == null ? _controller.text.trim() : 'Photo';
    final submittedRevision = _draftRevision;
    if (text.isEmpty) return;
    setState(() => _sending = true);
    AppStatusSnackBar.showLoading(context, message: 'Sending message...');
    final result = await _chat.send(text, imageBase64: imageBase64);
    if (!mounted) return;
    AppStatusSnackBar.dismiss(context);
    result.when(
      success: (_) {
        if (imageBase64 == null &&
            submittedRevision == _draftRevision &&
            _controller.text.trim() == text) {
          _controller.clear();
        }
        AppStatusSnackBar.show(
          context,
          message: 'Message sent successfully.',
          type: AppStatusSnackBarType.success,
        );
      },
      failure: (failure) {
        AppStatusSnackBar.show(
          context,
          message: failure.message,
          type: AppStatusSnackBarType.error,
        );
      },
    );
    if (mounted) {
      setState(() => _sending = false);
    }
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
      builder: (context, data) {
        if (_threadId.trim().isEmpty) {
          return Center(
            child: Text(
              'This homeowner conversation is unavailable right now.',
              style: TextStyle(
                color: AppColors.mutedFor(context),
                fontSize: data.sp(14).clamp(12.0, 14.0),
              ),
            ),
          );
        }

        return StreamBuilder(
          stream: _chat.stream,
          initialData: _chat.state,
          builder: (context, snapshot) {
            final result = snapshot.data;
            final chat = result is Success<PublicLeadChatSnapshot>
                ? result.value
                : null;
            final failure = result is ResultFailure<PublicLeadChatSnapshot>
                ? result.error
                : null;
            final messages = chat?.messages ?? const <PublicLeadChatMessage>[];
            if (messages.length > _previousMessageCount &&
                _firstMessageId != null &&
                messages.first.id != _firstMessageId &&
                messages.last.id == _lastMessageId &&
                _scrollController.hasClients) {
              final previousExtent = _scrollController.position.maxScrollExtent;
              final previousOffset = _scrollController.offset;
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (!mounted || !_scrollController.hasClients) return;
                final position = _scrollController.position;
                _scrollController.jumpTo(
                  (previousOffset + position.maxScrollExtent - previousExtent)
                      .clamp(
                        position.minScrollExtent,
                        position.maxScrollExtent,
                      ),
                );
              });
            }
            if (messages.isNotEmpty) _firstMessageId = messages.first.id;
            _previousMessageCount = messages.length;
            if (messages.isNotEmpty && messages.last.id != _lastMessageId) {
              final nearBottom =
                  !_scrollController.hasClients ||
                  _scrollController.position.extentAfter < 80;
              if (_lastMessageId == null || nearBottom) _scrollToBottom();
              _lastMessageId = messages.last.id;
            }
            final replyEnabled = chat?.replyEnabled ?? false;
            final peerTitle = chat?.peerTitle.trim().isNotEmpty == true
                ? chat!.peerTitle.trim()
                : _peerTitle;
            final avatarUrl = chat?.avatarUrl.trim().isNotEmpty == true
                ? chat!.avatarUrl.trim()
                : _avatarUrl;

            return Column(
              children: [
                _buildHeader(
                  context,
                  data,
                  title: peerTitle,
                  avatarUrl: avatarUrl,
                  peerUserId: chat?.peerUserId ?? '',
                ),
                if (!replyEnabled)
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      data.sx(20),
                      data.sy(12),
                      data.sx(20),
                      0,
                    ),
                    child: Container(
                      width: double.infinity,
                      padding: EdgeInsets.all(data.sx(12)),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF7E6),
                        borderRadius: BorderRadius.circular(data.sr(14)),
                        border: Border.all(color: const Color(0xFFF6C453)),
                      ),
                      child: Text(
                        'This homeowner lead is visible, but reply is locked until your subscription is active.',
                        style: TextStyle(
                          color: const Color(0xFF7A5A00),
                          fontSize: data.sp(12.5).clamp(11.5, 13.0),
                          height: 1.35,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                Expanded(
                  child: failure != null && messages.isEmpty
                      ? Center(
                          child: Padding(
                            padding: EdgeInsets.all(data.sx(24)),
                            child: Text(
                              failure.message,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: AppColors.mutedFor(context),
                                fontSize: data.sp(14).clamp(12.0, 14.0),
                              ),
                            ),
                          ),
                        )
                      : messages.isEmpty
                      ? Center(
                          child: Padding(
                            padding: EdgeInsets.all(data.sx(24)),
                            child: Text(
                              'No messages in this conversation yet.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: AppColors.mutedFor(context),
                                fontSize: data.sp(14).clamp(12.0, 14.0),
                              ),
                            ),
                          ),
                        )
                      : ListView.builder(
                          controller: _scrollController,
                          padding: EdgeInsets.fromLTRB(
                            data.sx(20),
                            data.sy(16),
                            data.sx(20),
                            data.sy(10),
                          ),
                          itemCount: messages.length + 1,
                          itemBuilder: (context, index) {
                            if (index == 0) {
                              return messages.length < _chat.limit
                                  ? const SizedBox.shrink()
                                  : TextButton(
                                      onPressed: _chat.loadEarlier,
                                      child: const Text(
                                        'Load earlier messages',
                                      ),
                                    );
                            }
                            final message = messages[index - 1];
                            final isMe =
                                message.senderId == chat?.currentUserId;
                            final isImage =
                                message.messageType == _msgTypeImage &&
                                message.imageBase64.trim().isNotEmpty;
                            Uint8List? imageBytes;
                            if (isImage) {
                              try {
                                imageBytes = base64Decode(message.imageBase64);
                              } catch (_) {}
                            }
                            final visibleText =
                                isImage &&
                                    message.text.trim() == _imagePlaceholderText
                                ? ''
                                : message.text;
                            return Padding(
                              padding: EdgeInsets.only(bottom: data.sy(16)),
                              child: message.product != null
                                  ? Align(
                                      alignment: isMe
                                          ? Alignment.centerRight
                                          : Alignment.centerLeft,
                                      child: ChatProduct(
                                        product: message.product!,
                                      ),
                                    )
                                  : isMe
                                  ? _rightBubble(
                                      data,
                                      text: visibleText,
                                      time: _timeLabel(message.createdAt),
                                      imageBytes: imageBytes,
                                    )
                                  : _leftBubble(
                                      context,
                                      data,
                                      title: peerTitle,
                                      avatarUrl: avatarUrl,
                                      text: visibleText,
                                      time: _timeLabel(message.createdAt),
                                      imageBytes: imageBytes,
                                    ),
                            );
                          },
                        ),
                ),
                _buildComposer(data, replyEnabled),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildHeader(
    BuildContext context,
    ResponsivePageData data, {
    required String title,
    required String avatarUrl,
    required String peerUserId,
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
              if (Navigator.of(context).canPop()) {
                Navigator.of(context).maybePop();
                return;
              }
              context.goNamed(_popRoute ?? AppRouter.fabricatorMessages);
            },
            borderRadius: BorderRadius.circular(data.sr(12)),
            child: SizedBox(
              width: data.sr(20),
              height: data.sr(20),
              child: Icon(
                Icons.arrow_back_rounded,
                size: data.sr(20),
                color: isDark ? AppColors.darkText : const Color(0xFF323232),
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
            clipBehavior: Clip.antiAlias,
            child: avatarUrl.trim().isNotEmpty
                ? FirestoreImage(
                    uri: avatarUrl.trim(),
                    fit: BoxFit.cover,
                    width: double.infinity,
                    height: double.infinity,
                    placeholder: Icon(
                      Icons.person_outline_rounded,
                      color: AppColors.primaryGrStart,
                      size: data.sr(22),
                    ),
                  )
                : Icon(
                    Icons.person_outline_rounded,
                    color: AppColors.primaryGrStart,
                    size: data.sr(22),
                  ),
          ),
          SizedBox(width: data.sx(12)),
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: isDark ? AppColors.darkText : const Color(0xFF23323A),
                fontSize: data.sp(16).clamp(15.0, 16.0),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          PopupMenuButton<String>(
            tooltip: 'Conversation safety',
            onSelected: (value) {
              if (value == 'report') {
                _reportConversation(peerUserId);
              } else if (value == 'block') {
                _blockUser(peerUserId);
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: 'report',
                child: ListTile(
                  leading: Icon(Icons.flag_outlined),
                  title: Text('Report conversation'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              PopupMenuItem(
                value: 'block',
                child: ListTile(
                  leading: Icon(Icons.block),
                  title: Text('Block homeowner'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _reportConversation(String peerUserId) async {
    final reason = await showDialog<String>(
      context: context,
      builder: (context) {
        final controller = TextEditingController();
        return AlertDialog(
          title: const Text('Report conversation'),
          content: TextField(
            controller: controller,
            maxLength: 160,
            minLines: 2,
            maxLines: 4,
            decoration: const InputDecoration(
              hintText: 'Describe the safety concern',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(controller.text),
              child: const Text('Submit'),
            ),
          ],
        );
      },
    );
    if (!mounted || reason == null) return;
    final result = await _repository.reportConversation(
      threadId: _threadId,
      reportedUserId: peerUserId,
      reason: reason,
    );
    if (!mounted) return;
    result.when(
      success: (_) => AppStatusSnackBar.show(
        context,
        message: 'Report submitted for review.',
        type: AppStatusSnackBarType.success,
      ),
      failure: (failure) => AppStatusSnackBar.show(
        context,
        message: failure.message,
        type: AppStatusSnackBarType.error,
      ),
    );
  }

  Future<void> _blockUser(String peerUserId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Block homeowner?'),
        content: const Text(
          'New messages between you will be blocked. You can contact support to reverse this action.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Block'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final result = await _repository.blockUser(peerUserId);
    if (!mounted) return;
    result.when(
      success: (_) {
        AppStatusSnackBar.show(
          context,
          message: 'Homeowner blocked.',
          type: AppStatusSnackBarType.success,
        );
        Navigator.of(context).maybePop();
      },
      failure: (failure) => AppStatusSnackBar.show(
        context,
        message: failure.message,
        type: AppStatusSnackBarType.error,
      ),
    );
  }

  Widget _buildComposer(ResponsivePageData data, bool replyEnabled) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canSend =
        replyEnabled && _controller.text.trim().isNotEmpty && !_sending;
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
                controller: _controller,
                enabled: replyEnabled,
                minLines: 1,
                maxLines: 4,
                onChanged: (_) => setState(() => _draftRevision++),
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => canSend ? _send() : null,
                style: TextStyle(
                  color: isDark ? AppColors.darkText : const Color(0xFF646464),
                  fontSize: data.sp(13).clamp(12.0, 13.0),
                  fontWeight: FontWeight.w500,
                ),
                decoration: InputDecoration(
                  border: InputBorder.none,
                  isDense: true,
                  hintText: replyEnabled
                      ? 'Reply to homeowner'
                      : 'Subscription required to reply',
                  prefixIcon: IconButton(
                    tooltip: 'Send photo',
                    onPressed: replyEnabled && !_sending ? _sendPhoto : null,
                    icon: const Icon(Icons.attach_file_rounded),
                  ),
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
            InkWell(
              onTap: canSend ? _send : null,
              borderRadius: BorderRadius.circular(data.sr(999)),
              child: Container(
                width: data.sr(38).clamp(36.0, 40.0),
                height: data.sr(38).clamp(36.0, 40.0),
                decoration: BoxDecoration(
                  gradient: canSend ? AppColors.primaryGrGradient : null,
                  color: canSend
                      ? null
                      : (isDark
                            ? AppColors.darkSurface
                            : const Color(0xFFE5E7EB)),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: _sending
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
                          color: canSend
                              ? Colors.white
                              : (isDark
                                    ? AppColors.darkMutedText
                                    : const Color(0xFF9CA3AF)),
                          size: data.sr(18),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _leftBubble(
    BuildContext context,
    ResponsivePageData data, {
    required String title,
    required String avatarUrl,
    required String text,
    required String time,
    Uint8List? imageBytes,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: data.sr(40),
          height: data.sr(40),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.primaryGrStart),
          ),
          clipBehavior: Clip.antiAlias,
          child: avatarUrl.trim().isNotEmpty
              ? FirestoreImage(
                  uri: avatarUrl.trim(),
                  fit: BoxFit.cover,
                  width: double.infinity,
                  height: double.infinity,
                  placeholder: Icon(
                    Icons.person_outline_rounded,
                    size: data.sr(22),
                    color: AppColors.primaryGrStart,
                  ),
                )
              : Icon(
                  Icons.person_outline_rounded,
                  size: data.sr(22),
                  color: AppColors.primaryGrStart,
                ),
        ),
        SizedBox(width: data.sx(10)),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: isDark ? AppColors.darkText : const Color(0xFF646464),
                  fontSize: data.sp(14).clamp(13.0, 14.0),
                  fontWeight: FontWeight.w500,
                ),
              ),
              SizedBox(height: data.sy(8)),
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: data.sx(12),
                  vertical: data.sy(9),
                ),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkSurfaceElevated : Colors.white,
                  borderRadius: BorderRadius.only(
                    topRight: Radius.circular(data.sr(20)),
                    bottomLeft: Radius.circular(data.sr(20)),
                    bottomRight: Radius.circular(data.sr(20)),
                  ),
                ),
                child: _bubbleBody(
                  context,
                  data,
                  message: text,
                  imageBytes: imageBytes,
                  textStyle: TextStyle(
                    color: isDark
                        ? AppColors.darkText
                        : const Color(0xFF646464),
                    fontSize: data.sp(12).clamp(11.0, 12.0),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              SizedBox(height: data.sy(8)),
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
          ),
        ),
      ],
    );
  }

  Widget _rightBubble(
    ResponsivePageData data, {
    required String text,
    required String time,
    Uint8List? imageBytes,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Align(
      alignment: Alignment.centerRight,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: data.sx(12),
              vertical: data.sy(9),
            ),
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkSurfaceElevated : Colors.white,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(data.sr(20)),
                bottomLeft: Radius.circular(data.sr(20)),
                bottomRight: Radius.circular(data.sr(20)),
              ),
            ),
            child: _bubbleBody(
              context,
              data,
              message: text,
              imageBytes: imageBytes,
              textStyle: TextStyle(
                color: isDark ? AppColors.darkText : const Color(0xFF646464),
                fontSize: data.sp(14).clamp(13.0, 14.0),
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          SizedBox(height: data.sy(8)),
          Text(
            time,
            style: TextStyle(
              color: isDark ? AppColors.darkMutedText : const Color(0xFF797C7B),
              fontSize: data.sp(10).clamp(9.0, 10.0),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _bubbleBody(
    BuildContext context,
    ResponsivePageData data, {
    required String message,
    Uint8List? imageBytes,
    required TextStyle textStyle,
  }) {
    final bytes = imageBytes;
    final hasImage = bytes != null && bytes.isNotEmpty;
    final hasText = message.trim().isNotEmpty;
    if (!hasImage && !hasText) {
      return Text('...', style: textStyle);
    }
    final maxWidth = data.sx(220).clamp(160.0, 280.0);
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final cacheSide = (maxWidth * 2 * dpr).round().clamp(1, 4096);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (hasImage)
          ClipRRect(
            borderRadius: BorderRadius.circular(data.sr(12)),
            child: Image.memory(
              bytes,
              width: maxWidth,
              fit: BoxFit.cover,
              cacheWidth: cacheSide,
              cacheHeight: cacheSide,
              gaplessPlayback: true,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
          ),
        if (hasImage && hasText) SizedBox(height: data.sy(8)),
        if (hasText) Text(message, style: textStyle),
      ],
    );
  }
}
