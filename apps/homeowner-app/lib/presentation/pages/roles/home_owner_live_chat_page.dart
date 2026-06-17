import 'dart:async';

import 'package:app/core/home_owner/homeowner_messaging_center.dart';
import 'package:app/core/services/home_owner_ai_chat_client.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/presentation/widgets/app_message_popup.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Support chat backed by [support_threads] / [homeownerEnsureSupportThread].
class HomeOwnerLiveChatPage extends StatefulWidget {
  const HomeOwnerLiveChatPage({super.key});

  @override
  State<HomeOwnerLiveChatPage> createState() => _HomeOwnerLiveChatPageState();
}

class _HomeOwnerLiveChatPageState extends State<HomeOwnerLiveChatPage> {
  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  late final TextEditingController _messageController;
  late final ValueNotifier<bool> _hasInputNotifier;
  final HomeOwnerAiChatClient _aiClient = HomeOwnerAiChatClient();

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _messagesSub;
  List<QueryDocumentSnapshot<Map<String, dynamic>>> _messages = [];
  bool _primed = false;

  String _threadId = '';
  String _chatTitle = 'Support';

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
    if (_threadId.isNotEmpty) return;
    final routeArgs = ModalRoute.of(context)?.settings.arguments;
    var mode = 'support';
    if (routeArgs is Map) {
      final m = routeArgs['mode']?.toString().trim();
      if (m != null && m.isNotEmpty) mode = m;
      final t = routeArgs['title']?.toString().trim();
      if (t != null && t.isNotEmpty) _chatTitle = t;
    }
    if (mode != 'support') {
      _chatTitle = 'Support';
    }
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || uid.isEmpty) return;
    _threadId = homeownerSupportThreadDocId(uid);
    unawaited(homeownerEnsureSupportThread(uid));
    _attachMessagesListener();
  }

  void _attachMessagesListener() {
    if (_threadId.isEmpty) return;
    final q = FirebaseFirestore.instance
        .collection('support_threads')
        .doc(_threadId)
        .collection('messages')
        .orderBy('createdAt', descending: false);

    _messagesSub = q.snapshots().listen((snap) {
      if (!_primed) {
        _primed = true;
        setState(() => _messages = snap.docs);
        _scrollToBottom();
        return;
      }
      setState(() => _messages = snap.docs);
      _scrollToBottom();
    });
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // ListView scroll handled in build if we add controller - skip for short support chats
    });
  }

  void _onMessageChanged() {
    final hasInput = _messageController.text.trim().isNotEmpty;
    if (_hasInputNotifier.value != hasInput) {
      _hasInputNotifier.value = hasInput;
    }
  }

  @override
  void dispose() {
    _messagesSub?.cancel();
    _messageController.removeListener(_onMessageChanged);
    _messageController.dispose();
    _hasInputNotifier.dispose();
    _aiClient.close();
    super.dispose();
  }

  List<HomeOwnerAiChatMessage> _historyForAi(String uid) {
    return _messages
        .map((doc) {
          final data = doc.data();
          final senderId = (data['senderId'] ?? '').toString();
          final text = (data['text'] ?? '').toString().trim();
          if (text.isEmpty) return null;
          final role = senderId == uid ? 'user' : 'assistant';
          return HomeOwnerAiChatMessage(role: role, content: text);
        })
        .whereType<HomeOwnerAiChatMessage>()
        .toList();
  }

  Future<void> _sendAiReply({
    required String uid,
    required String userText,
  }) async {
    if (_threadId.isEmpty) return;
    final threadRef =
        FirebaseFirestore.instance.collection('support_threads').doc(_threadId);
    try {
      final reply = await _aiClient.sendMessage(
        history: _historyForAi(uid),
        userMessage: userText,
      );
      final msgRef = threadRef.collection('messages').doc();
      final batch = FirebaseFirestore.instance.batch();
      batch.set(msgRef, {
        'senderId': 'support_ai',
        'text': reply,
        'createdAt': FieldValue.serverTimestamp(),
      });
      batch.set(
        threadRef,
        {
          'lastMessage': reply.length > 200
              ? '${reply.substring(0, 200)}…'
              : reply,
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
      await batch.commit();
    } catch (e) {
      final fallback =
          e.toString().replaceFirst('Bad state: ', '').trim().isEmpty
          ? 'Sorry, I am having trouble replying right now. Please try again in a moment.'
          : e.toString().replaceFirst('Bad state: ', '').trim();
      final msgRef = threadRef.collection('messages').doc();
      await msgRef.set({
        'senderId': 'support_ai',
        'text': fallback,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
  }

  Future<void> _send() async {
    final text = _messageController.text.trim();
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (text.isEmpty || uid == null || uid.isEmpty || _threadId.isEmpty) {
      return;
    }
    _messageController.clear();
    _hasInputNotifier.value = false;
    setState(() {});

    final threadRef =
        FirebaseFirestore.instance.collection('support_threads').doc(_threadId);
    final msgRef = threadRef.collection('messages').doc();
    final batch = FirebaseFirestore.instance.batch();
    batch.set(msgRef, {
      'senderId': uid,
      'text': text,
      'createdAt': FieldValue.serverTimestamp(),
    });
    batch.set(
      threadRef,
      {
        'lastMessage': text.length > 200 ? '${text.substring(0, 200)}…' : text,
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
    try {
      await batch.commit();
      unawaited(_sendAiReply(uid: uid, userText: text));
    } catch (e) {
      if (mounted) {
        await AppMessagePopup.show(
          context,
          message: 'Could not send: $e',
          isError: true,
        );
      }
    }
  }

  String _timeLabel(dynamic createdAt) {
    if (createdAt is! Timestamp) return '';
    return DateFormat.jm().format(createdAt.toDate().toLocal());
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    final headerIcon = Icons.support_agent_rounded;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final background = isDark
        ? AppColors.darkBackground
        : const Color(0xFFF0F5F3);
    final mutedText = isDark
        ? AppColors.darkMutedText
        : const Color(0xFF797C7B);

    return ResponsivePage(
      designWidth: _designWidth,
      designHeight: _designHeight,
      backgroundColor: background,
      statusBarForegroundColor: isDark ? Colors.white : Colors.black,
      resizeToAvoidBottomInset: true,
      builder: (context, data) {
        final contentWidth = (data.width * 0.92).clamp(320.0, 860.0);
        final horizontalInset = ((data.width - contentWidth) / 2).clamp(
          16.0,
          72.0,
        );
        if (uid.isEmpty) {
          return Column(
            children: [
              _buildHeader(context, data, _chatTitle, headerIcon),
              Expanded(
                child: Center(
                  child: Padding(
                    padding: EdgeInsets.all(data.sx(24)),
                    child: Text(
                      'Sign in to contact support.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: mutedText,
                        fontSize: data.sp(14).clamp(12.0, 14.0),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        }

        return Column(
          children: [
            _buildHeader(context, data, _chatTitle, headerIcon),
            Expanded(
              child: ListView.builder(
                padding: EdgeInsets.fromLTRB(
                  horizontalInset,
                  data.sy(16),
                  horizontalInset,
                  data.sy(12),
                ),
                itemCount: _messages.length,
                itemBuilder: (context, i) {
                  final doc = _messages[i];
                  final m = doc.data();
                  final senderId = (m['senderId'] ?? '').toString();
                  final text = (m['text'] ?? '').toString();
                  final isMe = senderId == uid;
                  return Padding(
                    padding: EdgeInsets.only(bottom: data.sy(16)),
                    child: isMe
                        ? _rightBubble(data, text, _timeLabel(m['createdAt']))
                        : _leftSupportBubble(
                            data,
                            message: text,
                            time: _timeLabel(m['createdAt']),
                          ),
                  );
                },
              ),
            ),
            _buildComposer(data),
          ],
        );
      },
    );
  }

  Widget _buildHeader(
    BuildContext context,
    ResponsivePageData data,
    String title,
    IconData headerIcon,
  ) {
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
            onTap: () => Navigator.of(context).maybePop(),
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
            child: Icon(
              headerIcon,
              color: AppColors.primaryGrStart,
              size: data.sr(24),
            ),
          ),
          SizedBox(width: data.sx(12)),
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: isDark ? AppColors.darkText : const Color(0xFF4A5565),
                fontSize: data.sp(16).clamp(15.0, 16.0),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _leftSupportBubble(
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
                    color: isDark ? AppColors.darkText : const Color(0xFF646464),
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
            padding: EdgeInsets.symmetric(
              horizontal: data.sx(12),
              vertical: data.sy(10),
            ),
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkSurfaceElevated : Colors.white,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(data.sr(20)),
                bottomLeft: Radius.circular(data.sr(20)),
                bottomRight: Radius.circular(data.sr(20)),
              ),
            ),
            child: Text(
              text,
              style: TextStyle(
                color: isDark ? AppColors.darkText : const Color(0xFF646464),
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

  Widget _buildComposer(ResponsivePageData data) {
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
          color: isDark ? AppColors.darkSurfaceElevated : const Color(0xFFF8F8F8),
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
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _send(),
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
                return InkWell(
                  onTap: hasInput ? _send : null,
                  child: Icon(
                    Icons.send_outlined,
                    color: hasInput
                        ? AppColors.primaryGrStart
                        : (isDark
                              ? AppColors.darkMutedText
                              : const Color(0xFF797C7B)),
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
}
