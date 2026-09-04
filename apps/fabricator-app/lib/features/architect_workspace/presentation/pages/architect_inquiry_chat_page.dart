import 'dart:async';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/architect_workspace/data/architect_inquiry.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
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
  final Stream<QuerySnapshot<Map<String, dynamic>>>? messageSnapshots;

  @override
  State<ArchitectInquiryChatPage> createState() =>
      _ArchitectInquiryChatPageState();
}

class _ArchitectInquiryChatPageState extends State<ArchitectInquiryChatPage> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  bool _sending = false;
  String? _lastMessageId;
  DateTime? _peerReadAt;
  StreamSubscription<DateTime?>? _receiptSubscription;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _markRead();
    });
    if (widget.messageSnapshots == null) {
      _receiptSubscription = ArchitectInquiryRepository.instance
          .watchHomeownerReadAt(widget.inquiry.id)
          .listen((value) {
            if (mounted) setState(() => _peerReadAt = value);
          }, onError: (Object _) {});
    }
  }

  Future<void> _markRead() async {
    try {
      await FirebaseFirestore.instance
          .collection('architect_inquiries')
          .doc(widget.inquiry.id)
          .update({
            'architectUnread': false,
            'architectLastReadAt': FieldValue.serverTimestamp(),
          });
    } catch (_) {}
  }

  CollectionReference<Map<String, dynamic>> get _messages => FirebaseFirestore
      .instance
      .collection('architect_inquiries')
      .doc(widget.inquiry.id)
      .collection('messages');

  @override
  void dispose() {
    _receiptSubscription?.cancel();
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    final user = FirebaseAuth.instance.currentUser;
    if (text.isEmpty || user == null || _sending) return;
    setState(() => _sending = true);
    try {
      final now = FieldValue.serverTimestamp();
      final message = _messages.doc();
      final batch = FirebaseFirestore.instance.batch();
      batch.set(message, {
        'senderId': user.uid,
        'senderRole': 'architect',
        'text': text,
        'createdAt': now,
      });
      batch.update(
        FirebaseFirestore.instance
            .collection('architect_inquiries')
            .doc(widget.inquiry.id),
        {
          'status': 'responded',
          'architectMessage': text,
          'lastMessageSenderId': user.uid,
          'lastMessageSenderRole': 'architect',
          'homeownerUnread': true,
          'architectUnread': false,
          'lastMessageAt': now,
          'updatedAt': now,
        },
      );
      await batch.commit();
      if (!mounted) return;
      _controller.clear();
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
                child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream:
                      widget.messageSnapshots ??
                      _messages.orderBy('createdAt').snapshots(),
                  builder: (context, snapshot) {
                    final docs = snapshot.data?.docs ?? const [];
                    if (snapshot.hasError) {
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
                    if (lastId != _lastMessageId) {
                      final nearBottom =
                          !_scrollController.hasClients ||
                          _scrollController.position.extentAfter < 120;
                      _lastMessageId = lastId;
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (!mounted) return;
                        _markRead();
                        if (nearBottom && _scrollController.hasClients) {
                          _scrollController.jumpTo(
                            _scrollController.position.maxScrollExtent,
                          );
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
                      itemCount: docs.length + (hasBriefMessage ? 1 : 0),
                      itemBuilder: (context, index) {
                        final Map<String, dynamic> data = hasBriefMessage
                            ? (index == 0
                                  ? <String, dynamic>{
                                      'senderId': inquiry.homeownerUid,
                                      'senderRole': 'homeowner',
                                      'text': inquiry.description,
                                      'createdAt': inquiry.createdAt,
                                    }
                                  : docs[index - 1].data())
                            : docs[index].data();
                        final mine =
                            data['senderId'] ==
                            FirebaseAuth.instance.currentUser?.uid;
                        return _WhatsAppMessageBubble(
                          text: '${data['text'] ?? ''}',
                          mine: mine,
                          timestamp: _messageTime(context, data['createdAt']),
                          read:
                              data['createdAt'] is Timestamp &&
                              _peerReadAt != null &&
                              !(data['createdAt'] as Timestamp)
                                  .toDate()
                                  .isAfter(_peerReadAt!),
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
                          prefixIcon: const Icon(
                            Icons.emoji_emotions_outlined,
                            color: Color(0xFF667A82),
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
    final date = value is Timestamp
        ? value.toDate()
        : value is DateTime
        ? value
        : null;
    if (date == null) return 'now';
    return MaterialLocalizations.of(
      context,
    ).formatTimeOfDay(TimeOfDay.fromDateTime(date));
  }
}

class _WhatsAppMessageBubble extends StatelessWidget {
  const _WhatsAppMessageBubble({
    required this.read,
    required this.text,
    required this.mine,
    required this.timestamp,
  });

  final String text;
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
              child: Text(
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
