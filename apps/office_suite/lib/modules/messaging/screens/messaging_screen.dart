import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:office_suite/core/logging/office_suite_logger.dart';
import 'package:office_suite/models/chat_models.dart';
import 'package:office_suite/services/auth_service.dart';
import 'package:office_suite/services/messaging_service.dart';
import 'package:office_suite/services/user_management_service.dart';
import 'package:office_suite/theme/app_theme.dart';
import 'package:office_suite/theme/breakpoints.dart';
import 'package:office_suite/modules/messaging/widgets/chat_ui.dart';
import 'package:intl/intl.dart';

enum _ThreadMenuAction { deleteForMe }

class MessagingScreen extends StatefulWidget {
  const MessagingScreen({super.key, required this.role});
  final String role;

  @override
  State<MessagingScreen> createState() => _MessagingScreenState();
}

class _MessagingScreenState extends State<MessagingScreen>
    with TickerProviderStateMixin {
  final _messaging = MessagingService();
  final _auth = AuthService();
  final _searchCtrl = TextEditingController();
  final _messageCtrl = TextEditingController();

  ChatThreadModel? _selectedThread;
  bool _sending = false;
  String _search = '';

  late TabController _tabCtrl;
  late final AnimationController _entranceController;
  late final AnimationController _ambientController;
  final _dateFmt = DateFormat('d MMM');
  final _timeFmt = DateFormat('hh:mm a');

  String get _myUid => _auth.currentUser?.uid ?? '';

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    )..forward();
    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 7),
    )..repeat(reverse: true);
    _tabCtrl = TabController(length: 2, vsync: this);
    _searchCtrl.addListener(
      () => setState(() => _search = _searchCtrl.text.toLowerCase()),
    );
  }

  @override
  void dispose() {
    _entranceController.dispose();
    _ambientController.dispose();
    _tabCtrl.dispose();
    _searchCtrl.dispose();
    _messageCtrl.dispose();
    super.dispose();
  }

  Future<void> _openThread(ChatThreadModel thread) async {
    OfficeSuiteLogger.messaging(
      'openThread threadId=${thread.id} myUid=$_myUid participants=${thread.participants}',
    );
    setState(() => _selectedThread = thread);
    await _messaging.markEmployeeThreadRead(
      threadId: thread.id,
      userId: _myUid,
    );
  }

  Future<void> _toggleSelectedThreadBookmark() async {
    final thread = _selectedThread;
    if (thread == null) return;
    final shouldStar = !thread.starredBy.contains(_myUid);
    try {
      OfficeSuiteLogger.messaging(
        'toggleSelectedThreadBookmark threadId=${thread.id} shouldStar=$shouldStar userId=$_myUid',
      );
      await _messaging.toggleEmployeeThreadStar(
        threadId: thread.id,
        userId: _myUid,
        starred: shouldStar,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            shouldStar
                ? 'Conversation saved to bookmarks.'
                : 'Conversation removed from bookmarks.',
          ),
        ),
      );
    } catch (e) {
      OfficeSuiteLogger.messaging(
        'toggleSelectedThreadBookmark error threadId=${thread.id} userId=$_myUid error=$e',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  Future<void> _deleteSelectedThreadForMe() async {
    final thread = _selectedThread;
    if (thread == null) return;
    final confirmed =
        await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Delete conversation'),
            content: const Text(
              'This removes the conversation from your inbox only. '
              'The other participant keeps their chat history.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Delete'),
              ),
            ],
          ),
        ) ??
        false;
    if (!confirmed) return;

    try {
      OfficeSuiteLogger.messaging(
        'deleteSelectedThreadForMe threadId=${thread.id} userId=$_myUid',
      );
      await _messaging.hideEmployeeThreadForUser(
        threadId: thread.id,
        userId: _myUid,
      );
      if (!mounted) return;
      setState(() => _selectedThread = null);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Conversation deleted from your inbox.')),
      );
    } catch (e) {
      OfficeSuiteLogger.messaging(
        'deleteSelectedThreadForMe error threadId=${thread.id} userId=$_myUid error=$e',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  // ── Send ─────────────────────────────────────────────────────────────────

  Future<void> _sendText() async {
    if (_selectedThread == null || _sending) return;
    final text = _messageCtrl.text.trim();
    if (text.isEmpty) return;
    final traceId = OfficeSuiteLogger.ensureTraceId('messaging');
    OfficeSuiteLogger.uiAction(
      'messaging_send_text_tap',
      feature: 'messaging',
      route: '/messaging',
      uid: _myUid,
      fields: <String, Object?>{
        'threadId': _selectedThread!.id,
        'length': text.length,
        'traceId': traceId,
      },
    );
    setState(() => _sending = true);
    try {
      OfficeSuiteLogger.messaging(
        'sendText threadId=${_selectedThread!.id} userId=$_myUid length=${text.length}',
        fields: <String, Object?>{'traceId': traceId},
      );
      await _messaging.sendEmployeeText(
        threadId: _selectedThread!.id,
        senderId: _myUid,
        senderRole: widget.role,
        text: text,
        traceId: traceId,
      );
      _messageCtrl.clear();
    } catch (e) {
      OfficeSuiteLogger.messaging(
        'sendText error threadId=${_selectedThread?.id} userId=$_myUid error=$e',
        fields: <String, Object?>{'traceId': traceId},
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _sendMedia() async {
    if (_selectedThread == null || _sending) return;
    final pick = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const [
        'jpg',
        'jpeg',
        'png',
        'webp',
        'mp4',
        'mov',
        'webm',
      ],
      withData: true,
    );
    if (pick == null || pick.files.isEmpty) return;
    final file = pick.files.first;
    final bytes = file.bytes;
    if (bytes == null) return;
    final ext = (file.extension ?? '').toLowerCase();
    final isVideo = {'mp4', 'mov', 'webm'}.contains(ext);
    final mime = isVideo ? 'video/$ext' : 'image/$ext';
    if (bytes.length > MessagingService.maxMediaBytes) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('File exceeds 10MB limit.')));
      return;
    }
    final traceId = OfficeSuiteLogger.ensureTraceId('messaging');
    OfficeSuiteLogger.uiAction(
      'messaging_send_media_tap',
      feature: 'messaging',
      route: '/messaging',
      uid: _myUid,
      fields: <String, Object?>{
        'threadId': _selectedThread!.id,
        'fileName': file.name,
        'mimeType': mime,
        'bytes': bytes.length,
        'traceId': traceId,
      },
    );
    setState(() => _sending = true);
    try {
      OfficeSuiteLogger.messaging(
        'sendMedia threadId=${_selectedThread!.id} userId=$_myUid file=${file.name} bytes=${bytes.length} mime=$mime',
        fields: <String, Object?>{'traceId': traceId},
      );
      await _messaging.sendEmployeeMedia(
        threadId: _selectedThread!.id,
        senderId: _myUid,
        senderRole: widget.role,
        bytes: bytes,
        fileName: file.name,
        mimeType: mime,
        traceId: traceId,
      );
    } catch (e) {
      OfficeSuiteLogger.messaging(
        'sendMedia error threadId=${_selectedThread?.id} userId=$_myUid error=$e',
        fields: <String, Object?>{'traceId': traceId},
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  // ── Layout ────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    OfficeSuiteLogger.page(
      'messaging_screen_build role=${widget.role} uid=$_myUid selectedThread=${_selectedThread?.id}',
    );
    return StreamBuilder<Object?>(
      stream: _auth.authStateChanges,
      builder: (context, authSnap) {
        if (_myUid.trim().isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }

        final compact = AppBreakpoints.of(context) != ScreenTier.expanded;

        if (compact) {
          return _selectedThread != null
              ? _buildChatPanel()
              : _buildThreadColumn();
        }
        return ColoredBox(
          color: AppColors.background,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                SizedBox(width: 390, child: _buildThreadColumn()),
                const SizedBox(width: 14),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: _selectedThread == null
                        ? _EmptyConversation(
                            entrance: _entranceController,
                            ambient: _ambientController,
                            onNewChat: () => _showNewChatDialog(context),
                          )
                        : _buildChatPanel(),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ── Thread column ─────────────────────────────────────────────────────────

  Widget _buildThreadColumn() {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFD7E6DF)),
        boxShadow: AppShadow.card,
      ),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF0C4638), Color(0xFF26775D)],
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.18),
                    ),
                  ),
                  child: const Icon(
                    Icons.forum_rounded,
                    color: Colors.white,
                    size: 23,
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Conversations',
                        style: AppText.h2.copyWith(color: Colors.white),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Your Office Suite inbox',
                        style: AppText.bodySmall.copyWith(
                          color: Colors.white.withValues(alpha: 0.72),
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton.filled(
                  tooltip: 'New conversation',
                  onPressed: () => _showNewChatDialog(context),
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: const Color(0xFF155A46),
                  ),
                  icon: const Icon(Icons.edit_rounded, size: 18),
                ),
              ],
            ),
          ),
          // ── Search + new chat ──────────────────────────────────────
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    height: 44,
                    decoration: BoxDecoration(
                      color: kInputBg,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: TextField(
                      controller: _searchCtrl,
                      style: AppText.bodySmall,
                      decoration: InputDecoration(
                        hintText: 'Search conversations…',
                        hintStyle: AppText.bodySmall.copyWith(
                          color: AppColors.textHint,
                        ),
                        prefixIcon: const Icon(
                          Icons.search,
                          size: 16,
                          color: AppColors.textHint,
                        ),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 10,
                        ),
                        suffixIcon: _search.isNotEmpty
                            ? GestureDetector(
                                onTap: _searchCtrl.clear,
                                child: const Icon(
                                  Icons.close,
                                  size: 14,
                                  color: AppColors.textHint,
                                ),
                              )
                            : null,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // ── Tabs ──────────────────────────────────────────────────
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.fromLTRB(14, 4, 14, 10),
            child: TabBar(
              controller: _tabCtrl,
              dividerColor: Colors.transparent,
              labelColor: Colors.white,
              unselectedLabelColor: AppColors.textSecondary,
              indicatorSize: TabBarIndicatorSize.tab,
              indicator: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(12),
              ),
              labelStyle: AppText.bodySmall.copyWith(
                fontWeight: FontWeight.w700,
              ),
              tabs: const [
                Tab(text: 'All'),
                Tab(text: 'Unread'),
              ],
            ),
          ),

          // ── List ──────────────────────────────────────────────────
          Expanded(
            child: StreamBuilder<List<ChatThreadModel>>(
              stream: _messaging.streamEmployeeThreadsForUser(_myUid),
              builder: (context, snap) {
                if (snap.hasError) {
                  OfficeSuiteLogger.messaging(
                    'thread_column stream error uid=$_myUid error=${snap.error}',
                  );
                  return Center(
                    child: Text(
                      'Error: ${snap.error}',
                      style: AppText.bodySmall.copyWith(color: AppColors.error),
                    ),
                  );
                }
                if (snap.connectionState == ConnectionState.waiting &&
                    !snap.hasData) {
                  OfficeSuiteLogger.messaging(
                    'thread_column waiting uid=$_myUid search=$_search tab=${_tabCtrl.index}',
                  );
                  return const Center(child: CircularProgressIndicator());
                }
                var all = snap.data ?? const <ChatThreadModel>[];
                OfficeSuiteLogger.messaging(
                  'thread_column snapshot uid=$_myUid docs=${all.length} search=$_search tab=${_tabCtrl.index}',
                );
                final selectedId = _selectedThread?.id;
                if (selectedId != null) {
                  ChatThreadModel? latestSelected;
                  for (final thread in all) {
                    if (thread.id == selectedId) {
                      latestSelected = thread;
                      break;
                    }
                  }
                  if (latestSelected == null) {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted && _selectedThread?.id == selectedId) {
                        setState(() => _selectedThread = null);
                      }
                    });
                  } else if (_selectedThread != latestSelected) {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted && _selectedThread?.id == selectedId) {
                        setState(() => _selectedThread = latestSelected);
                      }
                    });
                  }
                }
                if (_search.isNotEmpty) {
                  all = all
                      .where(
                        (t) => t.lastMessage.toLowerCase().contains(_search),
                      )
                      .toList();
                }

                final unreadList = all
                    .where((t) => (t.unreadCounts[_myUid] ?? 0) > 0)
                    .toList();

                if (all.isEmpty) {
                  return Center(
                    child: Text(
                      _search.isNotEmpty
                          ? 'No conversations match your search yet'
                          : 'No conversations yet',
                      style: AppText.bodySmall,
                    ),
                  );
                }

                return TabBarView(
                  controller: _tabCtrl,
                  children: [
                    _ThreadListView(
                      list: all,
                      myUid: _myUid,
                      selectedId: _selectedThread?.id,
                      dateFmt: _dateFmt,
                      onTap: _selectThread,
                    ),
                    unreadList.isEmpty
                        ? const Center(
                            child: Text(
                              'No unread messages',
                              style: AppText.bodySmall,
                            ),
                          )
                        : _ThreadListView(
                            list: unreadList,
                            myUid: _myUid,
                            selectedId: _selectedThread?.id,
                            dateFmt: _dateFmt,
                            onTap: _selectThread,
                          ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _selectThread(ChatThreadModel thread) => _openThread(thread);

  // ── Chat panel ────────────────────────────────────────────────────────────

  Widget _buildChatPanel() {
    final thread = _selectedThread!;
    final peerId = thread.participants.firstWhere(
      (id) => id != _myUid,
      orElse: () => '',
    );
    final isCompact = AppBreakpoints.of(context) != ScreenTier.expanded;

    return Column(
      children: [
        // Header
        _MessagingPeerTile(
          peerId: peerId,
          builder: (user) {
            final name = resolveName(user, peerId);
            final empId = (user?['employeeId'] ?? '').toString();
            final role = (user?['role'] ?? '').toString();
            return ChatHeader(
              name: name,
              employeeId: empId,
              role: role,
              avatarColor: roleColor(role),
              trailing: [
                ChatHeaderIcon(
                  icon: thread.starredBy.contains(_myUid)
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_border_rounded,
                  onTap: _toggleSelectedThreadBookmark,
                ),
                const SizedBox(width: 4),
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: PopupMenuButton<_ThreadMenuAction>(
                    tooltip: 'Conversation options',
                    icon: const Icon(
                      Icons.more_horiz_rounded,
                      size: 18,
                      color: AppColors.textSecondary,
                    ),
                    onSelected: (action) {
                      if (action == _ThreadMenuAction.deleteForMe) {
                        _deleteSelectedThreadForMe();
                      }
                    },
                    itemBuilder: (context) => const [
                      PopupMenuItem<_ThreadMenuAction>(
                        value: _ThreadMenuAction.deleteForMe,
                        child: Text('Delete for me'),
                      ),
                    ],
                  ),
                ),
              ],
              onBack: isCompact
                  ? () => setState(() => _selectedThread = null)
                  : null,
            );
          },
        ),

        // Messages
        Expanded(
          child: Container(
            color: kMsgBg,
            child: StreamBuilder<List<ChatMessageModel>>(
              stream: _messaging.streamEmployeeMessages(thread.id),
              builder: (context, snap) {
                if (snap.hasError) {
                  OfficeSuiteLogger.messaging(
                    'chat_panel message stream error threadId=${thread.id} error=${snap.error}',
                  );
                  return Center(
                    child: Text(
                      'Messages are unavailable: ${snap.error}',
                      style: AppText.bodySmall.copyWith(color: AppColors.error),
                      textAlign: TextAlign.center,
                    ),
                  );
                }
                final messages = snap.data ?? const <ChatMessageModel>[];
                OfficeSuiteLogger.messaging(
                  'chat_panel snapshot threadId=${thread.id} messages=${messages.length}',
                );
                if (messages.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.chat_bubble_outline,
                          size: 48,
                          color: AppColors.textHint.withValues(alpha: 0.4),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Start the conversation',
                          style: AppText.bodySmall,
                        ),
                      ],
                    ),
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  itemCount: messages.length,
                  itemBuilder: (context, i) {
                    final msg = messages[i];
                    final prev = i > 0 ? messages[i - 1] : null;
                    final showDate =
                        prev == null || !sameDay(prev.createdAt, msg.createdAt);
                    return Column(
                      children: [
                        if (showDate) DateSeparator(date: msg.createdAt),
                        MessageBubble(
                          message: msg,
                          mine: msg.senderId == _myUid,
                          timeLabel: _timeFmt.format(msg.createdAt),
                          peerId: peerId,
                        ),
                      ],
                    );
                  },
                );
              },
            ),
          ),
        ),

        // Input
        ChatInputBar(
          controller: _messageCtrl,
          sending: _sending,
          onSend: _sendText,
          onAttach: _sendMedia,
        ),
      ],
    );
  }

  // ── New Chat dialog ──────────────────────────────────────────────────────

  void _showNewChatDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => _NewChatDialog(
        messaging: _messaging,
        myUid: _myUid,
        currentUserRole: widget.role,
        onThreadStarted: (thread) async {
          await _openThread(thread);
        },
      ),
    );
  }
}

class _MessagingPeerTile extends StatelessWidget {
  const _MessagingPeerTile({required this.peerId, required this.builder});

  final String peerId;
  final Widget Function(Map<String, dynamic>? user) builder;

  @override
  Widget build(BuildContext context) {
    if (peerId.trim().isEmpty) {
      return builder(null);
    }

    return FutureBuilder<Map<String, dynamic>?>(
      future: loadMessagingUserByUid(peerId),
      builder: (context, snap) {
        if (snap.hasError) {
          OfficeSuiteLogger.messaging(
            'peer_tile lookup error peerId=$peerId error=${snap.error}',
          );
          return builder(null);
        }
        if (snap.hasData) {
          OfficeSuiteLogger.messaging(
            'peer_tile lookup result peerId=$peerId exists=${snap.data != null}',
          );
        }
        return builder(snap.data);
      },
    );
  }
}

// ─── Thread list view ─────────────────────────────────────────────────────────

class _ThreadListView extends StatelessWidget {
  const _ThreadListView({
    required this.list,
    required this.myUid,
    required this.selectedId,
    required this.dateFmt,
    required this.onTap,
  });

  final List<ChatThreadModel> list;
  final String myUid;
  final String? selectedId;
  final DateFormat dateFmt;
  final Future<void> Function(ChatThreadModel) onTap;

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      itemCount: list.length,
      itemBuilder: (context, i) {
        final thread = list[i];
        final peerId = thread.participants.firstWhere(
          (id) => id != myUid,
          orElse: () => '',
        );
        final unread = thread.unreadCounts[myUid] ?? 0;
        final selected = selectedId == thread.id;

        return _MessagingPeerTile(
          peerId: peerId,
          builder: (user) {
            final name = resolveName(user, peerId);
            final role = (user?['role'] ?? '').toString();
            final preview = thread.lastMessage.isEmpty
                ? 'No messages yet'
                : thread.lastMessage;

            return ThreadTile(
              name: name,
              role: role,
              preview: preview,
              time: fmtTime(thread.updatedAt, dateFmt),
              unread: unread,
              selected: selected,
              onTap: () => onTap(thread),
            );
          },
        );
      },
    );
  }
}

// ─── Empty state ──────────────────────────────────────────────────────────────

class _EmptyConversation extends StatelessWidget {
  const _EmptyConversation({
    required this.entrance,
    required this.ambient,
    required this.onNewChat,
  });
  final AnimationController entrance;
  final AnimationController ambient;
  final VoidCallback onNewChat;

  @override
  Widget build(BuildContext context) {
    final reveal = CurvedAnimation(
      parent: entrance,
      curve: Curves.easeOutCubic,
    );
    return Container(
      color: const Color(0xFFF4F8F6),
      child: Stack(
        children: [
          AnimatedBuilder(
            animation: ambient,
            builder: (context, child) => Positioned(
              right: -80 + (ambient.value * 35),
              top: -70 + (ambient.value * 22),
              child: Container(
                width: 280,
                height: 280,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.10),
                    width: 2,
                  ),
                ),
              ),
            ),
          ),
          Center(
            child: FadeTransition(
              opacity: reveal,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, 0.08),
                  end: Offset.zero,
                ).animate(reveal),
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 560),
                  margin: const EdgeInsets.all(32),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 48,
                    vertical: 42,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(color: const Color(0xFFD2E7DC)),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x16155A46),
                        blurRadius: 30,
                        offset: Offset(0, 14),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AnimatedBuilder(
                        animation: ambient,
                        builder: (context, child) => Transform.translate(
                          offset: Offset(0, -4 * ambient.value),
                          child: child,
                        ),
                        child: Container(
                          width: 92,
                          height: 92,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF155A46), AppColors.primary],
                            ),
                            borderRadius: BorderRadius.circular(28),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x334A8B6D),
                                blurRadius: 22,
                                offset: Offset(0, 10),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.mark_unread_chat_alt_rounded,
                            size: 42,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      const Text('Your Messages', style: AppText.h1),
                      const SizedBox(height: 8),
                      Text(
                        'Select a conversation to continue collaborating, or start a secure new chat with your team.',
                        style: AppText.body.copyWith(
                          color: AppColors.textSecondary,
                          height: 1.55,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 24),
                      FilledButton.icon(
                        onPressed: onNewChat,
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 22,
                            vertical: 16,
                          ),
                        ),
                        icon: const Icon(Icons.edit_rounded, size: 18),
                        label: const Text('Start New Conversation'),
                      ),
                      const SizedBox(height: 18),
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 14,
                        runSpacing: 8,
                        children: const [
                          _MessagingTrustItem(
                            icon: Icons.bolt_rounded,
                            label: 'Real-time',
                          ),
                          _MessagingTrustItem(
                            icon: Icons.attach_file_rounded,
                            label: 'Media ready',
                          ),
                          _MessagingTrustItem(
                            icon: Icons.groups_rounded,
                            label: 'Team connected',
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MessagingTrustItem extends StatelessWidget {
  const _MessagingTrustItem({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: AppColors.primary),
        const SizedBox(width: 5),
        Text(label, style: AppText.label),
      ],
    );
  }
}

// ─── New Chat dialog ──────────────────────────────────────────────────────────

class _NewChatDialog extends StatefulWidget {
  const _NewChatDialog({
    required this.messaging,
    required this.myUid,
    required this.currentUserRole,
    required this.onThreadStarted,
  });

  final MessagingService messaging;
  final String myUid;
  final String currentUserRole;
  final Future<void> Function(ChatThreadModel thread) onThreadStarted;

  @override
  State<_NewChatDialog> createState() => _NewChatDialogState();
}

class _NewChatDialogState extends State<_NewChatDialog> {
  final _searchCtrl = TextEditingController();
  Map<String, dynamic>? _targetUser;
  List<Map<String, dynamic>> _results = const [];
  String? _lookupError;
  bool _searching = false;
  bool _creating = false;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _searchEmployees() async {
    final query = _searchCtrl.text.trim();
    final traceId = OfficeSuiteLogger.ensureTraceId('messaging');
    setState(() {
      _lookupError = null;
      _targetUser = null;
      _results = const [];
      _searching = true;
    });
    if (query.isEmpty) {
      setState(() {
        _searching = false;
        _lookupError = 'Enter a name or email to search';
      });
      return;
    }
    try {
      OfficeSuiteLogger.uiAction(
        'messaging_search_employee_tap',
        feature: 'messaging',
        route: '/messaging',
        uid: widget.myUid,
        fields: <String, Object?>{'query': query, 'traceId': traceId},
      );
      OfficeSuiteLogger.messaging(
        'new_chat search start query=$query viewerRole=${widget.currentUserRole} myUid=${widget.myUid}',
        fields: <String, Object?>{'traceId': traceId},
      );
      final list = await widget.messaging.searchEmployeesForMessaging(
        query: query,
        excludeUid: widget.myUid,
        viewerRole: widget.currentUserRole,
        traceId: traceId,
      );
      if (!mounted) return;
      setState(() {
        _results = list;
        _searching = false;
        if (list.isEmpty) {
          _lookupError = 'No employees match "$query"';
        } else if (list.length == 1) {
          _targetUser = list.first;
        }
      });
      OfficeSuiteLogger.messaging(
        'new_chat search result query=$query results=${list.length} selected=${_targetUser?['uid']}',
        fields: <String, Object?>{'traceId': traceId},
      );
    } catch (e) {
      OfficeSuiteLogger.messaging(
        'new_chat search error query=$query myUid=${widget.myUid} error=$e',
        fields: <String, Object?>{'traceId': traceId},
      );
      if (!mounted) return;
      setState(() {
        _searching = false;
        _lookupError =
            'Search failed because the employee directory could not be read. Details: $e';
      });
    }
  }

  void _selectEmployee(Map<String, dynamic> user) {
    final traceId = OfficeSuiteLogger.ensureTraceId('messaging');
    OfficeSuiteLogger.uiAction(
      'messaging_select_employee',
      feature: 'messaging',
      route: '/messaging',
      uid: widget.myUid,
      fields: <String, Object?>{
        'targetUid': user['uid'],
        'targetRole': user['role'],
        'traceId': traceId,
      },
    );
    OfficeSuiteLogger.messaging(
      'new_chat select employee uid=${user['uid']} role=${user['role']}',
      fields: <String, Object?>{'traceId': traceId},
    );
    setState(() {
      _targetUser = user;
      _lookupError = null;
    });
  }

  Future<void> _startOrOpenThread() async {
    final target = _targetUser;
    if (target == null || _creating) return;
    final traceId = OfficeSuiteLogger.ensureTraceId('messaging');
    setState(() => _creating = true);
    try {
      OfficeSuiteLogger.uiAction(
        'messaging_start_thread_tap',
        feature: 'messaging',
        route: '/messaging',
        uid: widget.myUid,
        fields: <String, Object?>{
          'targetUid': target['uid'],
          'targetRole': target['role'],
          'traceId': traceId,
        },
      );
      OfficeSuiteLogger.messaging(
        'new_chat start thread targetUid=${target['uid']} targetRole=${target['role']} myUid=${widget.myUid} viewerRole=${widget.currentUserRole}',
        fields: <String, Object?>{'traceId': traceId},
      );
      final threadId = await widget.messaging.getOrCreateEmployeeThread(
        currentUserId: widget.myUid,
        currentUserRole: widget.currentUserRole,
        peerUserId: (target['uid'] ?? '').toString(),
        peerRole: (target['role'] ?? '').toString(),
        traceId: traceId,
      );
      final snap = await FirebaseFirestore.instance
          .collection('chat_threads')
          .doc(threadId)
          .get(const GetOptions(source: Source.server));
      OfficeSuiteLogger.messaging(
        'new_chat load created thread threadId=$threadId exists=${snap.exists}',
        fields: <String, Object?>{'traceId': traceId},
      );
      if (!mounted) return;
      if (!snap.exists) {
        throw 'Chat thread was created but could not be loaded. Try again.';
      }
      final thread = ChatThreadModel.fromFirestore(snap);
      await widget.onThreadStarted(thread);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      OfficeSuiteLogger.messaging(
        'new_chat start error targetUid=${target['uid']} myUid=${widget.myUid} error=$e',
        fields: <String, Object?>{'traceId': traceId},
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 8, 0),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text('New Conversation', style: AppText.h2),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      controller: _searchCtrl,
                      textCapitalization: TextCapitalization.words,
                      autocorrect: false,
                      decoration: InputDecoration(
                        labelText: 'Search employee',
                        hintText: 'Name or work email',
                        prefixIcon: const Icon(Icons.search, size: 18),
                        suffixIcon: _searchCtrl.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear, size: 18),
                                onPressed: () {
                                  _searchCtrl.clear();
                                  setState(() {
                                    _results = const [];
                                    _targetUser = null;
                                    _lookupError = null;
                                  });
                                },
                              )
                            : null,
                      ),
                      onSubmitted: (_) => _searchEmployees(),
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: 12),
                    if (_searching)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (_results.isNotEmpty) ...[
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxHeight: 220),
                        child: ListView.separated(
                          shrinkWrap: true,
                          itemCount: _results.length,
                          separatorBuilder: (_, _) => const Divider(height: 1),
                          itemBuilder: (context, i) {
                            final user = _results[i];
                            final uid = (user['uid'] ?? '').toString();
                            final selected =
                                _targetUser?['uid']?.toString() == uid;
                            final name = resolveName(user, 'Employee');
                            final email = (user['email'] as String? ?? '')
                                .trim();
                            final empId = (user['employeeId'] as String? ?? '')
                                .trim();
                            return Material(
                              color: selected
                                  ? AppColors.primary.withValues(alpha: 0.08)
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(12),
                              child: ListTile(
                                dense: true,
                                selected: selected,
                                leading: CircleAvatar(
                                  radius: 18,
                                  backgroundColor: AppColors.primary.withValues(
                                    alpha: 0.12,
                                  ),
                                  child: Text(
                                    name.isNotEmpty
                                        ? name[0].toUpperCase()
                                        : '?',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ),
                                title: Text(
                                  name,
                                  style: AppText.body.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: Text(
                                  [
                                    if (email.isNotEmpty) email,
                                    if (empId.isNotEmpty) empId,
                                  ].join(' • '),
                                  style: AppText.label,
                                ),
                                onTap: () => _selectEmployee(user),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _searching ? null : _searchEmployees,
                            icon: const Icon(Icons.search, size: 16),
                            label: const Text('Search'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: _targetUser == null || _creating
                                ? null
                                : _startOrOpenThread,
                            icon: _creating
                                ? const SizedBox(
                                    width: 14,
                                    height: 14,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.chat_outlined, size: 16),
                            label: const Text('Start Chat'),
                          ),
                        ),
                      ],
                    ),
                    if (_targetUser != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.06),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: AppColors.primary.withValues(alpha: 0.2),
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: AppColors.primary.withValues(
                                  alpha: 0.12,
                                ),
                                shape: BoxShape.circle,
                              ),
                              child: Center(
                                child: Text(
                                  (resolveName(_targetUser, 'U').isNotEmpty)
                                      ? resolveName(
                                          _targetUser,
                                          'U',
                                        )[0].toUpperCase()
                                      : 'U',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  (resolveName(_targetUser, '')),
                                  style: AppText.body.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  officeRoleDisplayName(
                                    (_targetUser!['role'] ?? '').toString(),
                                  ),
                                  style: AppText.label,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (_lookupError != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        _lookupError!,
                        style: AppText.bodySmall.copyWith(
                          color: AppColors.error,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
