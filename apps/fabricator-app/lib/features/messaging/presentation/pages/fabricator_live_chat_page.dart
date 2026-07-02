import 'package:go_router/go_router.dart';
import 'dart:async';

import 'package:app/core/utils/app_router.dart';
import 'package:app/core/fabricator/fabricator_access.dart';
import 'package:app/core/fabricator/fabricator_support_thread.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/core/shared/presentation/widgets/app_message_popup.dart';
import 'package:app/core/shared/presentation/widgets/responsive_page.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class FabricatorLiveChatPage extends StatefulWidget {
  const FabricatorLiveChatPage({super.key});

  @override
  State<FabricatorLiveChatPage> createState() => _FabricatorLiveChatPageState();
}

class _FabricatorLiveChatPageState extends State<FabricatorLiveChatPage> {
  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  late final TextEditingController _messageController;
  late final ValueNotifier<bool> _hasInputNotifier;

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _messagesSub;
  List<QueryDocumentSnapshot<Map<String, dynamic>>> _messages = [];
  bool _primed = false;

  String _threadId = '';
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
    if (_threadId.isNotEmpty) return;
    final routeArgs = ModalRoute.of(context)?.settings.arguments;
    var mode = 'support';
    if (routeArgs is Map) {
      final routeMode = routeArgs['mode']?.toString().trim();
      if (routeMode != null && routeMode.isNotEmpty) mode = routeMode;
      final routeTitle = routeArgs['title']?.toString().trim();
      if (routeTitle != null && routeTitle.isNotEmpty) _chatTitle = routeTitle;
      final routePop = routeArgs[AppRouter.fabricatorPopRouteKey]
          ?.toString()
          .trim();
      if (routePop != null && routePop.isNotEmpty) {
        _popRoute = routePop;
      }
    }
    if (mode != 'support') _chatTitle = 'Support';
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || uid.isEmpty) return;
    _threadId = fabricatorSupportThreadDocId(uid);
    unawaited(fabricatorEnsureSupportThread(uid));
    _attachMessagesListener();
  }

  void _attachMessagesListener() {
    if (_threadId.isEmpty) return;
    final query = FirebaseFirestore.instance
        .collection('support_threads')
        .doc(_threadId)
        .collection('messages')
        .orderBy('createdAt', descending: false);

    _messagesSub = query.snapshots().listen((snap) {
      if (!_primed) {
        _primed = true;
        setState(() => _messages = snap.docs);
        return;
      }
      setState(() => _messages = snap.docs);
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
    super.dispose();
  }

  Future<void> _send() async {
    final text = _messageController.text.trim();
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (text.isEmpty || uid == null || uid.isEmpty || _threadId.isEmpty) return;

    _messageController.clear();
    _hasInputNotifier.value = false;
    setState(() {});

    final threadRef = FirebaseFirestore.instance
        .collection('support_threads')
        .doc(_threadId);
    final msgRef = threadRef.collection('messages').doc();
    final batch = FirebaseFirestore.instance.batch();
    batch.set(msgRef, {
      'senderId': uid,
      'text': text,
      'createdAt': FieldValue.serverTimestamp(),
    });
    batch.set(threadRef, {
      'lastMessage': text.length > 200 ? '${text.substring(0, 200)}…' : text,
      'updatedAt': FieldValue.serverTimestamp(),
      'requesterRole': 'fabricator',
    }, SetOptions(merge: true));
    try {
      await batch.commit();
    } catch (error) {
      if (!mounted) return;
      await AppMessagePopup.show(
        context,
        message: 'Could not send: $error',
        isError: true,
      );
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
      builder: (context, data) {
        if (uid.isEmpty) {
          return _buildLiveChatAccessGate(
            context: context,
            data: data,
            headerTitle: 'Support',
            title: 'Sign in to contact support.',
            messageColor: mutedText,
            headerIcon: Icons.support_agent_rounded,
            popRoute: _popRoute,
          );
        }

        return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('users')
              .doc(uid)
              .snapshots(),
          builder: (context, userSnap) {
            if (userSnap.hasData &&
                !isAllowedFabricatorUser(userSnap.data?.data())) {
              return _buildLiveChatAccessGate(
                context: context,
                data: data,
                headerTitle: 'Support',
                title:
                    'This support chat is available for Fabricator accounts only.',
                messageColor: mutedText,
                headerIcon: Icons.support_agent_rounded,
                popRoute: _popRoute,
              );
            }

            return Column(
              children: [
                _buildHeader(context, data, _chatTitle, headerIcon),
                Expanded(
                  child: ListView.builder(
                    padding: EdgeInsets.fromLTRB(
                      data.sx(20),
                      data.sy(16),
                      data.sx(20),
                      data.sy(12),
                    ),
                    itemCount: _messages.length,
                    itemBuilder: (context, index) {
                      final doc = _messages[index];
                      final message = doc.data();
                      final senderId = (message['senderId'] ?? '').toString();
                      final text = (message['text'] ?? '').toString();
                      final isMe = senderId == uid;
                      return Padding(
                        padding: EdgeInsets.only(bottom: data.sy(16)),
                        child: isMe
                            ? _rightBubble(
                                data,
                                text,
                                _timeLabel(message['createdAt']),
                              )
                            : _leftSupportBubble(
                                data,
                                message: text,
                                time: _timeLabel(message['createdAt']),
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
                  onPressed: hasInput ? _send : null,
                  icon: Icon(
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
            final nav = Navigator.of(context);
            if (nav.canPop()) {
              nav.pop();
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


