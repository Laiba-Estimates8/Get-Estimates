import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:app/app/router/app_router.dart';
import 'package:app/core/navigation/route_args.dart';
import 'package:app/core/fabricator/fabricator_access.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class FabricatorBidChatPage extends StatefulWidget {
  const FabricatorBidChatPage({super.key});

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  @override
  State<FabricatorBidChatPage> createState() => _FabricatorBidChatPageState();
}

class _FabricatorBidChatPageState extends State<FabricatorBidChatPage> {
  static const _designWidth = FabricatorBidChatPage._designWidth;
  static const _designHeight = FabricatorBidChatPage._designHeight;

  static const _msgTypeImage = 'image';
  static const _photoPlaceholder = 'Photo';

  final TextEditingController _controller = TextEditingController();
  final ScrollController _scroll = ScrollController();

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _sub;
  List<QueryDocumentSnapshot<Map<String, dynamic>>> _messages = [];

  bool _routeParsed = false;
  bool _primed = false;
  String _bidProjectId = '';
  String _vendorId = '';
  String _peerTitle = 'Chat';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_routeParsed) return;
    _routeParsed = true;
    final a = RouteArgs.fromContext(context);
    _bidProjectId = RouteArgs.string(a, 'bidProjectId') ?? '';
    _vendorId = RouteArgs.string(a, 'vendorId') ?? '';
    _peerTitle = RouteArgs.string(a, 'peerTitle') ?? 'Chat';
    _attachListener();
  }

  void _attachListener() {
    if (_bidProjectId.isEmpty || _vendorId.isEmpty) return;
    final q = FirebaseFirestore.instance
        .collection('bid_projects')
        .doc(_bidProjectId)
        .collection('vendor_chats')
        .doc(_vendorId)
        .collection('messages')
        .orderBy('createdAt', descending: false);

    _sub = q.snapshots().listen((snap) {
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
      if (!_scroll.hasClients) return;
      _scroll.jumpTo(_scroll.position.maxScrollExtent);
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (text.isEmpty || uid == null || uid.isEmpty) return;
    if (_bidProjectId.isEmpty || _vendorId.isEmpty) return;
    _controller.clear();
    setState(() {});
    try {
      await FirebaseFirestore.instance
          .collection('bid_projects')
          .doc(_bidProjectId)
          .collection('vendor_chats')
          .doc(_vendorId)
          .collection('messages')
          .add({
        'senderId': uid,
        'text': text,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not send: $e')),
        );
      }
    }
  }

  String _timeLabel(dynamic createdAt) {
    if (createdAt is! Timestamp) return '';
    return DateFormat.jm().format(createdAt.toDate());
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    final mutedText = AppColors.isDark(context)
        ? AppColors.darkMutedText
        : const Color(0xFF6A6A6A);

    return ResponsivePage(
      designWidth: _designWidth,
      designHeight: _designHeight,
      backgroundColor: const Color(0xFFF0F5F3),
      statusBarForegroundColor: Colors.black,
      builder: (context, data) {
        if (uid.isEmpty) {
          return _buildBidChatAccessGate(
            context: context,
            data: data,
            title: 'Sign in to access this chat.',
            message: 'Sign in to see your message thread.',
            mutedText: mutedText,
          );
        }

        return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance.collection('fabricators').doc(uid).snapshots(),
          builder: (context, userSnap) {
            if (userSnap.hasData &&
                !isAllowedFabricatorUser(userSnap.data?.data())) {
              return _buildBidChatAccessGate(
                context: context,
                data: data,
                title: 'This conversation is not available.',
                message:
                    'This chat is available for Fabricator accounts only.',
                mutedText: mutedText,
              );
            }

        if (_bidProjectId.isEmpty || _vendorId.isEmpty) {
              return _buildBidChatAccessGate(
                context: context,
                data: data,
                title: 'This conversation is not available.',
                message: 'This conversation is not available.',
                mutedText: mutedText,
              );
            }

            return Column(
              children: [
                _buildHeader(context, data, _peerTitle),
                Expanded(
                  child: ListView.builder(
                    controller: _scroll,
                    padding: EdgeInsets.fromLTRB(
                      data.sx(20),
                      data.sy(20),
                      data.sx(20),
                      data.sy(10),
                    ),
                    itemCount: _messages.length,
                    itemBuilder: (context, i) {
                      final doc = _messages[i];
                      final m = doc.data();
                      final senderId = (m['senderId'] ?? '').toString();
                      final rawText = (m['text'] ?? '').toString();
                      final b64 = (m['imageBase64'] ?? '').toString();
                      final isImage =
                          (m['messageType'] ?? '').toString() == _msgTypeImage &&
                              b64.isNotEmpty;
                      Uint8List? imageBytes;
                      if (isImage) {
                        try {
                          imageBytes = base64Decode(b64);
                        } catch (_) {}
                      }
                      final hideCaption = isImage &&
                          rawText.trim() == _photoPlaceholder;
                      final textForBubble = hideCaption ? '' : rawText;
                      final isMe = senderId == uid;
                      return Padding(
                        padding: EdgeInsets.only(bottom: data.sy(20)),
                        child: isMe
                            ? _rightBubble(
                                data,
                                text: textForBubble.trim().isEmpty
                                    ? null
                                    : textForBubble,
                                imageBytes: imageBytes,
                                time: _timeLabel(m['createdAt']),
                              )
                            : _leftBubble(
                                data,
                                message: textForBubble,
                                imageBytes: imageBytes,
                                showAvatar: true,
                                showName: true,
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
      },
    );
  }

  Widget _buildHeader(
    BuildContext context,
    ResponsivePageData data,
    String title,
  ) {
    return _buildBidChatHeader(context, data, title);
  }

  Widget _leftBubble(
    ResponsivePageData data, {
    required String message,
    Uint8List? imageBytes,
    required bool showAvatar,
    required bool showName,
    required String time,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showAvatar)
          Container(
            width: data.sr(40),
            height: data.sr(40),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.primaryGrStart),
            ),
            child: Icon(
              Icons.person_rounded,
              size: data.sr(22),
              color: AppColors.primaryGrStart,
            ),
          ),
        if (showAvatar) SizedBox(width: data.sx(10)),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (showName)
                Text(
                  _peerTitle,
                  style: TextStyle(
                    color: const Color(0xFF646464),
                    fontSize: data.sp(14).clamp(13.0, 14.0),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              if (showName) SizedBox(height: data.sy(8)),
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: data.sx(12),
                  vertical: data.sy(9),
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.only(
                    topRight: Radius.circular(data.sr(20)),
                    bottomLeft: Radius.circular(data.sr(20)),
                    bottomRight: Radius.circular(data.sr(20)),
                  ),
                ),
                child: _bubbleBody(
                  data,
                  message: message,
                  imageBytes: imageBytes,
                  textStyle: TextStyle(
                    color: const Color(0xFF646464),
                    fontSize: data.sp(12).clamp(11.0, 12.0),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              SizedBox(height: data.sy(8)),
              Text(
                time,
                style: TextStyle(
                  color: const Color(0xFF797C7B),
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
    String? text,
    Uint8List? imageBytes,
    required String time,
  }) {
    final textStyle = TextStyle(
      color: const Color(0xFF646464),
      fontSize: data.sp(14).clamp(13.0, 14.0),
      fontWeight: FontWeight.w500,
    );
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
              color: Colors.white,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(data.sr(20)),
                bottomLeft: Radius.circular(data.sr(20)),
                bottomRight: Radius.circular(data.sr(20)),
              ),
            ),
            child: _bubbleBody(
              data,
              message: text ?? '',
              imageBytes: imageBytes,
              textStyle: textStyle,
            ),
          ),
          SizedBox(height: data.sy(8)),
          Text(
            time,
            style: TextStyle(
              color: const Color(0xFF797C7B),
              fontSize: data.sp(10).clamp(9.0, 10.0),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _bubbleBody(
    ResponsivePageData data, {
    required String message,
    Uint8List? imageBytes,
    required TextStyle textStyle,
  }) {
    final bytes = imageBytes;
    final hasImg = bytes != null && bytes.isNotEmpty;
    final hasTxt = message.trim().isNotEmpty;
    if (!hasImg && !hasTxt) {
      return Text('…', style: textStyle);
    }
    final maxW = data.sx(220).clamp(160.0, 280.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (bytes != null && bytes.isNotEmpty)
          ClipRRect(
            borderRadius: BorderRadius.circular(data.sr(12)),
            child: Image.memory(
              bytes,
              width: maxW,
              fit: BoxFit.cover,
              gaplessPlayback: true,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
          ),
        if (hasImg && hasTxt) SizedBox(height: data.sy(8)),
        if (hasTxt) Text(message, style: textStyle),
      ],
    );
  }

  Widget _buildComposer(ResponsivePageData data) {
    final canSend = _controller.text.trim().isNotEmpty;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        data.sx(20),
        data.sy(15),
        data.sx(20),
        data.bottomOffset + data.sy(12),
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Color(0x1A224630),
            blurRadius: 7.7,
            offset: Offset(0, -3),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: data.sy(40).clamp(38.0, 42.0),
              padding: EdgeInsets.symmetric(horizontal: data.sx(12)),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(data.sr(24)),
                border: Border.all(color: const Color(0xFFE6E6E6)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      onChanged: (_) => setState(() {}),
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      style: TextStyle(
                        color: const Color(0xFF646464),
                        fontSize: data.sp(12).clamp(11.0, 12.0),
                        fontWeight: FontWeight.w500,
                      ),
                      decoration: InputDecoration(
                        border: InputBorder.none,
                        isDense: true,
                        hintText: 'Write your message',
                        hintStyle: TextStyle(
                          color: const Color(0xFF797C7B),
                          fontSize: data.sp(12).clamp(11.0, 12.0),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                  InkWell(
                    onTap: canSend ? _send : null,
                    child: Icon(
                      Icons.send_rounded,
                      size: data.sr(22),
                      color: canSend
                          ? AppColors.primaryGrStart
                          : const Color(0xFF797C7B),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Widget _buildBidChatAccessGate({
  required BuildContext context,
  required ResponsivePageData data,
  required String title,
  required String message,
  required Color mutedText,
  String? fallbackRoute,
}) {
  return Column(
    children: [
      _buildBidChatHeader(
        context,
        data,
        title,
        fallbackRoute: fallbackRoute,
      ),
      Expanded(
        child: Center(
          child: Padding(
            padding: EdgeInsets.all(data.sx(24)),
            child: Text(
              message,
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

Widget _buildBidChatHeader(
  BuildContext context,
  ResponsivePageData data,
  String title, {
  String? fallbackRoute,
}) {
  return Container(
    width: double.infinity,
    padding: EdgeInsets.fromLTRB(
      data.sx(20),
      data.topOffset + data.sy(34),
      data.sx(20),
      data.sy(10),
    ),
    decoration: const BoxDecoration(
      color: Colors.white,
      boxShadow: [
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
            final nav = Navigator.of(context);
            if (nav.canPop()) {
              nav.pop();
              return;
            }
            nav.pushReplacementNamed(
              fallbackRoute ?? AppRouter.fabricatorMessages,
            );
          },
          borderRadius: BorderRadius.circular(data.sr(12)),
          child: SizedBox(
            width: data.sr(20),
            height: data.sr(20),
            child: Icon(
              Icons.arrow_back_rounded,
              size: data.sr(20),
              color: const Color(0xFF323232),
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
            Icons.person_rounded,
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
              color: const Color(0xFF4A5565),
              fontSize: data.sp(16).clamp(15.0, 16.0),
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    ),
  );
}
