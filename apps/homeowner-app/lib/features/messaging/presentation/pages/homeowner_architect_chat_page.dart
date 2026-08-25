import 'package:app/core/navigation/route_args.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class HomeownerArchitectChatPage extends StatefulWidget {
  const HomeownerArchitectChatPage({super.key});

  @override
  State<HomeownerArchitectChatPage> createState() =>
      _HomeownerArchitectChatPageState();
}

class _HomeownerArchitectChatPageState
    extends State<HomeownerArchitectChatPage> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  bool _sending = false;

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  CollectionReference<Map<String, dynamic>> _messages(String inquiryId) =>
      FirebaseFirestore.instance
          .collection('architect_inquiries')
          .doc(inquiryId)
          .collection('messages');

  Future<void> _send(String inquiryId) async {
    final text = _controller.text.trim();
    final user = FirebaseAuth.instance.currentUser;
    if (text.isEmpty || user == null || _sending) return;
    setState(() => _sending = true);
    try {
      final now = FieldValue.serverTimestamp();
      final inquiry = FirebaseFirestore.instance
          .collection('architect_inquiries')
          .doc(inquiryId);
      final message = _messages(inquiryId).doc();
      final batch = FirebaseFirestore.instance.batch();
      batch.set(message, {
        'senderId': user.uid,
        'senderRole': 'homeowner',
        'text': text,
        'createdAt': now,
      });
      batch.update(inquiry, {
        'status': 'awaiting_response',
        'homeownerMessage': text,
        'lastMessageAt': now,
        'updatedAt': now,
      });
      await batch.commit();
      _controller.clear();
      _jumpToBottom();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Message could not be sent: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  void _jumpToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final args = RouteArgs.fromContext(context);
    final inquiryId = (RouteArgs.string(args, 'inquiryId') ?? '').trim();
    final homeownerName =
        RouteArgs.string(args, 'homeownerName')?.trim().isNotEmpty == true
        ? RouteArgs.string(args, 'homeownerName')!.trim()
        : 'Architect';
    final projectTitle =
        RouteArgs.string(args, 'projectTitle')?.trim().isNotEmpty == true
        ? RouteArgs.string(args, 'projectTitle')!.trim()
        : 'Architecture consultation';
    final brief = RouteArgs.string(args, 'brief') ?? '';
    final createdAt = RouteArgs.string(args, 'createdAt');

    return Scaffold(
      backgroundColor: const Color(0xFFEFE7DE),
      appBar: AppBar(
        backgroundColor: const Color(0xFF075E54),
        foregroundColor: Colors.white,
        titleSpacing: 0,
        title: Row(
          children: [
            const CircleAvatar(
              radius: 19,
              backgroundColor: Color(0xFFEAF4EF),
              child: Icon(Icons.architecture_rounded, color: Color(0xFF3F8062)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    homeownerName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    '$projectTitle · online conversation',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11, color: Color(0xFFD2F1E7)),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: const [Icon(Icons.more_vert_rounded)],
      ),
      body: Column(
        children: [
          Expanded(
            child: inquiryId.isEmpty
                ? const Center(child: Text('This conversation is unavailable.'))
                : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    stream: _messages(inquiryId).orderBy('createdAt').snapshots(),
                    builder: (context, snapshot) {
                      final docs = snapshot.data?.docs ?? const [];
                      final showBrief = brief.trim().isNotEmpty;
                      if (snapshot.hasError) {
                        return const Center(
                          child: Text('Conversation could not be loaded.'),
                        );
                      }
                      if (docs.isEmpty && !showBrief) {
                        return const Center(
                          child: Text('Send a message to start the conversation.'),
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
                        padding: const EdgeInsets.fromLTRB(14, 18, 14, 16),
                        itemCount: docs.length + (showBrief ? 1 : 0),
                        itemBuilder: (context, index) {
                          final data = showBrief
                              ? (index == 0
                                    ? <String, dynamic>{
                                        'senderId': FirebaseAuth.instance.currentUser?.uid,
                                        'text': brief,
                                        'createdAt': createdAt,
                                      }
                                    : docs[index - 1].data())
                              : docs[index].data();
                          final mine = data['senderId'] ==
                              FirebaseAuth.instance.currentUser?.uid;
                          return _WhatsAppBubble(
                            text: '${data['text'] ?? ''}',
                            mine: mine,
                            time: _time(context, data['createdAt']),
                          );
                        },
                      );
                    },
                  ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 7, 12, 10),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      minLines: 1,
                      maxLines: 4,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(inquiryId),
                      decoration: InputDecoration(
                        hintText: 'Write a message',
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
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: inquiryId.isEmpty || _sending
                        ? null
                        : () => _send(inquiryId),
                    style: IconButton.styleFrom(
                      backgroundColor: const Color(0xFF128C7E),
                      foregroundColor: Colors.white,
                      fixedSize: const Size(52, 52),
                    ),
                    icon: _sending
                        ? const SizedBox(
                            width: 19,
                            height: 19,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.send_rounded),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _time(BuildContext context, Object? value) {
    DateTime? date;
    if (value is Timestamp) date = value.toDate();
    if (value is DateTime) date = value;
    if (date == null && value is String) date = DateTime.tryParse(value);
    if (date == null) return 'now';
    return MaterialLocalizations.of(context).formatTimeOfDay(
      TimeOfDay.fromDateTime(date),
    );
  }
}

class _WhatsAppBubble extends StatelessWidget {
  const _WhatsAppBubble({required this.text, required this.mine, required this.time});

  final String text;
  final bool mine;
  final String time;

  @override
  Widget build(BuildContext context) => Align(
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
              BoxShadow(color: Color(0x14000000), blurRadius: 2, offset: Offset(0, 1)),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Flexible(
                child: Text(
                  text,
                  style: const TextStyle(color: Color(0xFF202C33), fontSize: 15, height: 1.28),
                ),
              ),
              const SizedBox(width: 7),
              Text(time, style: const TextStyle(color: Color(0xFF667781), fontSize: 10)),
              if (mine) ...[
                const SizedBox(width: 2),
                const Icon(Icons.done_all_rounded, size: 15, color: Color(0xFF53BDEB)),
              ],
            ],
          ),
        ),
      );
}
