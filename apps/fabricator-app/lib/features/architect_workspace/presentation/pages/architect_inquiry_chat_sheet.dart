import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/architect_workspace/data/architect_inquiry.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

Future<void> showArchitectInquiryChat(
  BuildContext context,
  ArchitectInquiry inquiry,
) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _ArchitectInquiryChatSheet(inquiry: inquiry),
  );
}

class _ArchitectInquiryChatSheet extends StatefulWidget {
  const _ArchitectInquiryChatSheet({required this.inquiry});

  final ArchitectInquiry inquiry;

  @override
  State<_ArchitectInquiryChatSheet> createState() =>
      _ArchitectInquiryChatSheetState();
}

class _ArchitectInquiryChatSheetState
    extends State<_ArchitectInquiryChatSheet> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  bool _sending = false;

  CollectionReference<Map<String, dynamic>> get _messages => FirebaseFirestore
      .instance
      .collection('architect_inquiries')
      .doc(widget.inquiry.id)
      .collection('messages');

  @override
  void dispose() {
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
          'lastMessage': text,
          'lastMessageSenderId': user.uid,
          'lastMessageAt': now,
          'updatedAt': now,
        },
      );
      await batch.commit();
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
    return FractionallySizedBox(
      heightFactor: .92,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.pageBackground(context),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: const BoxDecoration(
                      color: Color(0xFFEAF4EF),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.person_outline_rounded,
                      color: Color(0xFF3F8062),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          inquiry.homeownerName,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Text(
                          inquiry.projectTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: AppColors.mutedFor(context),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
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
              child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: _messages.orderBy('createdAt').snapshots(),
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
                  if (docs.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(28),
                        child: Text(
                          'The homeowner has shared a project brief. Send a warm first reply to begin the conversation.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppColors.mutedFor(context),
                            height: 1.4,
                          ),
                        ),
                      ),
                    );
                  }
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (_scrollController.hasClients) {
                      _scrollController.jumpTo(
                        _scrollController.position.maxScrollExtent,
                      );
                    }
                  });
                  return ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
                    itemCount: docs.length,
                    itemBuilder: (context, index) {
                      final data = docs[index].data();
                      final mine =
                          data['senderId'] ==
                          FirebaseAuth.instance.currentUser?.uid;
                      return Align(
                        alignment: mine
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: Container(
                          constraints: const BoxConstraints(maxWidth: 300),
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 11,
                          ),
                          decoration: BoxDecoration(
                            color: mine
                                ? const Color(0xFF3F8062)
                                : AppColors.surfaceFor(context),
                            borderRadius: BorderRadius.circular(17),
                            border: mine
                                ? null
                                : Border.all(
                                    color: AppColors.borderFor(context),
                                  ),
                          ),
                          child: Text(
                            '${data['text'] ?? ''}',
                            style: TextStyle(
                              color: mine
                                  ? Colors.white
                                  : AppColors.textFor(context),
                              height: 1.35,
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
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
                          fillColor: AppColors.surfaceFor(context),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(18),
                            borderSide: BorderSide(
                              color: AppColors.borderFor(context),
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(18),
                            borderSide: BorderSide(
                              color: AppColors.borderFor(context),
                            ),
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
                        backgroundColor: const Color(0xFF3F8062),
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
}
