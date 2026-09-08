import 'package:app/features/messaging/data/support/chat_photo_picker.dart';
import 'package:app/features/messaging/presentation/widgets/chat_photo.dart';
import 'package:app/features/messaging/presentation/widgets/chat_product.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/architect_workspace/data/architect_inquiry.dart';
import 'package:get_estimates_chat/get_estimates_chat.dart';
import 'package:flutter/material.dart';

Future<void> showArchitectInquiryChat(
  BuildContext context,
  ArchitectInquiry inquiry,
) async {
  await Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      builder: (_) => ArchitectInquiryChatPage(inquiry: inquiry),
      settings: const RouteSettings(name: 'architect-inquiry-chat'),
    ),
  );
}

class ArchitectInquiryChatPage extends StatefulWidget {
  const ArchitectInquiryChatPage({
    required this.inquiry,
    this.messageSnapshots,
    super.key,
  });

  final ArchitectInquiry inquiry;
  final Stream<ConversationState>? messageSnapshots;

  @override
  State<ArchitectInquiryChatPage> createState() =>
      _ArchitectInquiryChatPageState();
}

class _ArchitectInquiryChatPageState extends State<ArchitectInquiryChatPage> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  bool _sending = false;
  String? _lastMessageId;
  DateTime? _lastVisibleMessageAt;
  bool _readMarked = false;
  ConversationCubit? _chat;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_markRead);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _markRead();
    });
    if (widget.messageSnapshots == null) {
      _chat = ConversationCubit(
        ConversationActions(
          FirestoreDesignerConversation(
            inquiryId: widget.inquiry.id,
            senderRole: 'architect',
          ),
        ),
      );
    }
  }

  Future<void> _markRead() async {
    final seenAt = _lastVisibleMessageAt;
    if (_readMarked ||
        seenAt == null ||
        !mounted ||
        ModalRoute.of(context)?.isCurrent != true ||
        WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed ||
        !_scrollController.hasClients ||
        _scrollController.position.extentAfter > 1) {
      return;
    }
    _readMarked = true;
    try {
      _readMarked = await _chat!.markRead(seenAt);
    } catch (_) {
      _readMarked = false;
    }
  }

  @override
  void dispose() {
    _chat?.close();
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _send({bool photo = false}) async {
    final text = photo ? 'Photo' : _controller.text.trim();
    if (text.isEmpty || _chat == null || _sending) return;
    setState(() => _sending = true);
    try {
      final image = photo ? await pickChatPhoto() : null;
      if (photo && image == null) return;
      if (!mounted) return;
      await _chat!.send(text: text, imageBase64: image);
      if (!mounted) return;
      if (!photo && _controller.text.trim() == text) _controller.clear();
      if (_scrollController.hasClients) {
        await _scrollController.animateTo(
          _scrollController.position.maxScrollExtent + 90,
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOut,
        );
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Message could not be sent: $error')),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final inquiry = widget.inquiry;
    return Scaffold(
      backgroundColor: const Color(0xFFEFE7DE),
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: Column(
          children: [
            Container(
              color: const Color(0xFF075E54),
              padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    color: Colors.white,
                    icon: const Icon(Icons.arrow_back_rounded),
                  ),
                  Container(
                    width: 42,
                    height: 42,
                    decoration: const BoxDecoration(
                      color: Color(0xFFEAF4EF),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.person_outline_rounded,
                      color: Color(0xFF3F8062),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          inquiry.homeownerName,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          '${inquiry.projectTitle} · online conversation',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFFD2F1E7),
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.more_vert_rounded, color: Colors.white),
                ],
              ),
            ),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 18),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surfaceFor(context),
                borderRadius: BorderRadius.circular(17),
                border: Border.all(color: AppColors.borderFor(context)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.assignment_outlined,
                    color: Color(0xFF3F8062),
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      inquiry.description.isEmpty
                          ? 'No additional project brief provided.'
                          : inquiry.description,
                      style: TextStyle(
                        color: AppColors.mutedFor(context),
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: Container(
                color: const Color(0xFFEFE7DE),
                child: StreamBuilder<ConversationState>(
                  stream: widget.messageSnapshots ?? _chat!.stream,
                  initialData: _chat?.state,
                  builder: (context, snapshot) {
                    final state = snapshot.data ?? ConversationState();
                    final docs = state.messages;
                    final peerReadAt = state.peerReadAt;
                    if (snapshot.hasError ||
                        (state.error != null && docs.isEmpty)) {
                      return Center(
                        child: Text(
                          'Conversation could not be loaded.',
                          style: TextStyle(color: AppColors.mutedFor(context)),
                        ),
                      );
                    }
                    final hasBriefMessage = inquiry.description
                        .trim()
                        .isNotEmpty;
                    final lastId = docs.isEmpty ? null : docs.last.id;
                    final lastAt = docs.isEmpty ? null : docs.last.createdAt;
                    final receiptChanged = lastAt != _lastVisibleMessageAt;
                    _lastVisibleMessageAt =
                        docs.isNotEmpty && !docs.last.pending ? lastAt : null;
                    if (lastId != _lastMessageId || receiptChanged) {
                      final nearBottom =
                          !_scrollController.hasClients ||
                          _scrollController.position.extentAfter < 120;
                      _lastMessageId = lastId;
                      _readMarked = false;
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (!mounted) return;
                        if (nearBottom && _scrollController.hasClients) {
                          _scrollController.jumpTo(
                            _scrollController.position.maxScrollExtent,
                          );
                          _markRead();
                        }
                      });
                    }
                    if (docs.isEmpty && !hasBriefMessage) {
                      return const Center(
                        child: Text(
                          'No messages yet. Send a reply to start the conversation.',
                          style: TextStyle(color: Color(0xFF667A82)),
                        ),
                      );
                    }
                    return ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.fromLTRB(14, 18, 14, 16),
                      itemCount:
                          docs.length +
                          (hasBriefMessage ? 1 : 0) +
                          (state.hasEarlier ? 1 : 0),
                      itemBuilder: (context, rowIndex) {
                        final hasEarlier = state.hasEarlier;
                        if (hasEarlier && rowIndex == 0) {
                          return TextButton(
                            onPressed: state.loadingEarlier
                                ? null
                                : () => _chat?.loadEarlier(),
                            child: const Text('Load earlier messages'),
                          );
                        }
                        final index = rowIndex - (hasEarlier ? 1 : 0);
                        final data = hasBriefMessage && index == 0
                            ? ConversationMessage(
                                id: 'brief',
                                senderId: inquiry.homeownerUid,
                                text: inquiry.description,
                                createdAt: inquiry.createdAt,
                              )
                            : docs[index - (hasBriefMessage ? 1 : 0)];
                        final mine = data.senderId == _chat?.ownerId;
                        return _WhatsAppMessageBubble(
                          product: data.product,
                          text: data.text,
                          imageBase64: data.imageBase64,
                          mine: mine,
                          timestamp: _messageTime(context, data.createdAt),
                          read:
                              data.createdAt != null &&
                              !data.pending &&
                              peerReadAt != null &&
                              !data.createdAt!.isAfter(peerReadAt),
                        );
                      },
                    );
                  },
                ),
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _controller,
                        minLines: 1,
                        maxLines: 4,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _send(),
                        decoration: InputDecoration(
                          hintText: 'Write to ${inquiry.homeownerName}',
                          filled: true,
                          fillColor: Colors.white,
                          prefixIcon: IconButton(
                            tooltip: 'Send photo',
                            onPressed: _sending
                                ? null
                                : () => _send(photo: true),
                            icon: const Icon(Icons.attach_file_rounded),
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24),
                            borderSide: BorderSide.none,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 9),
                    IconButton.filled(
                      onPressed: _sending ? null : _send,
                      icon: _sending
                          ? const SizedBox(
                              width: 19,
                              height: 19,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.send_rounded),
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.primaryGrStart,
                        foregroundColor: Colors.white,
                        fixedSize: const Size(52, 52),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _messageTime(BuildContext context, Object? value) {
    final date = value is DateTime ? value : null;
    if (date == null) return 'now';
    return MaterialLocalizations.of(
      context,
    ).formatTimeOfDay(TimeOfDay.fromDateTime(date));
  }
}

class _WhatsAppMessageBubble extends StatelessWidget {
  const _WhatsAppMessageBubble({
    this.imageBase64 = '',
    this.product,
    required this.read,
    required this.text,
    required this.mine,
    required this.timestamp,
  });

  final String text;
  final String imageBase64;
  final Map<String, dynamic>? product;
  final bool mine;
  final bool read;
  final String timestamp;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 320),
        margin: const EdgeInsets.only(bottom: 7),
        padding: const EdgeInsets.fromLTRB(12, 8, 8, 7),
        decoration: BoxDecoration(
          color: mine ? const Color(0xFFD9FDD3) : Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(9),
            topRight: const Radius.circular(9),
            bottomLeft: Radius.circular(mine ? 9 : 2),
            bottomRight: Radius.circular(mine ? 2 : 9),
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x14000000),
              blurRadius: 2,
              offset: Offset(0, 1),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Flexible(
              child: product != null
                  ? ChatProduct(product: product!)
                  : imageBase64.isNotEmpty
                  ? ChatPhoto(encoded: imageBase64)
                  : Text(
                      text,
                      style: const TextStyle(
                        color: Color(0xFF202C33),
                        fontSize: 15,
                        height: 1.28,
                      ),
                    ),
            ),
            const SizedBox(width: 7),
            Text(
              timestamp,
              style: const TextStyle(color: Color(0xFF667781), fontSize: 10),
            ),
            if (mine) ...[
              const SizedBox(width: 2),
              Icon(
                Icons.done_all_rounded,
                size: 15,
                color: read ? const Color(0xFF53BDEB) : const Color(0xFF667781),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
