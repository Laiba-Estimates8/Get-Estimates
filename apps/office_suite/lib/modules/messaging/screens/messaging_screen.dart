import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:office_suite/models/chat_models.dart';
import 'package:office_suite/services/auth_service.dart';
import 'package:office_suite/services/messaging_service.dart';
import 'package:office_suite/theme/app_theme.dart';
import 'package:office_suite/theme/breakpoints.dart';
import 'package:office_suite/modules/messaging/widgets/chat_ui.dart';
import 'package:intl/intl.dart';

class MessagingScreen extends StatefulWidget {
  const MessagingScreen({super.key, required this.role});
  final String role;

  @override
  State<MessagingScreen> createState() => _MessagingScreenState();
}

class _MessagingScreenState extends State<MessagingScreen>
    with SingleTickerProviderStateMixin {
  final _messaging      = MessagingService();
  final _auth           = AuthService();
  final _searchCtrl     = TextEditingController();
  final _employeeIdCtrl = TextEditingController();
  final _messageCtrl    = TextEditingController();

  ChatThreadModel? _selectedThread;
  bool _sending  = false;
  bool _creating = false;
  Map<String, dynamic>? _targetUser;
  String? _lookupError;
  String  _search = '';

  late TabController _tabCtrl;
  final _dateFmt = DateFormat('d MMM');
  final _timeFmt = DateFormat('hh:mm a');

  String get _myUid => _auth.currentUser?.uid ?? '';

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
    _searchCtrl.addListener(
        () => setState(() => _search = _searchCtrl.text.toLowerCase()));
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    _searchCtrl.dispose();
    _employeeIdCtrl.dispose();
    _messageCtrl.dispose();
    super.dispose();
  }

  // ── Employee lookup ──────────────────────────────────────────────────────

  Future<void> _lookupEmployee() async {
    setState(() { _lookupError = null; _targetUser = null; });
    final data = await _messaging
        .lookupUserByEmployeeId(_employeeIdCtrl.text.trim());
    if (!mounted) return;
    if (data == null) {
      setState(() => _lookupError = 'Employee not found');
      return;
    }
    if ((data['uid'] as String?) == _myUid) {
      setState(() => _lookupError = 'You cannot message yourself');
      return;
    }
    if (!_messaging.canMessageRole((data['role'] ?? '').toString())) {
      setState(() => _lookupError = 'Messaging to this role is not allowed.');
      return;
    }
    setState(() => _targetUser = data);
  }

  Future<void> _startOrOpenThread() async {
    final target = _targetUser;
    if (target == null || _creating) return;
    setState(() => _creating = true);
    try {
      final threadId = await _messaging.getOrCreateEmployeeThread(
        currentUserId:   _myUid,
        currentUserRole: widget.role,
        peerUserId:  (target['uid']  ?? '').toString(),
        peerRole:    (target['role'] ?? '').toString(),
      );
      final snap = await FirebaseFirestore.instance
          .collection('chat_threads').doc(threadId).get();
      if (!mounted) return;
      setState(() {
        _selectedThread = ChatThreadModel.fromFirestore(snap);
        _messageCtrl.clear();
        _employeeIdCtrl.clear();
        _targetUser  = null;
        _lookupError = null;
      });
      await _messaging.markEmployeeThreadRead(
          threadId: threadId, userId: _myUid);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  // ── Send ─────────────────────────────────────────────────────────────────

  Future<void> _sendText() async {
    if (_selectedThread == null || _sending) return;
    final text = _messageCtrl.text.trim();
    if (text.isEmpty) return;
    setState(() => _sending = true);
    try {
      await _messaging.sendEmployeeText(
        threadId:   _selectedThread!.id,
        senderId:   _myUid,
        senderRole: widget.role,
        text:       text,
      );
      _messageCtrl.clear();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _sendMedia() async {
    if (_selectedThread == null || _sending) return;
    final pick = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const [
        'jpg', 'jpeg', 'png', 'webp', 'mp4', 'mov', 'webm'
      ],
      withData: true,
    );
    if (pick == null || pick.files.isEmpty) return;
    final file  = pick.files.first;
    final bytes = file.bytes;
    if (bytes == null) return;
    final ext     = (file.extension ?? '').toLowerCase();
    final isVideo = {'mp4', 'mov', 'webm'}.contains(ext);
    final mime    = isVideo ? 'video/$ext' : 'image/$ext';
    if (bytes.length > MessagingService.maxMediaBytes) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('File exceeds 10MB limit.')));
      return;
    }
    setState(() => _sending = true);
    try {
      await _messaging.sendEmployeeMedia(
        threadId:   _selectedThread!.id,
        senderId:   _myUid,
        senderRole: widget.role,
        bytes:      bytes,
        fileName:   file.name,
        mimeType:   mime,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  // ── Layout ────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final compact = AppBreakpoints.of(context) != ScreenTier.expanded;

    if (compact) {
      return _selectedThread != null
          ? _buildChatPanel()
          : _buildThreadColumn();
    }
    return Row(
      children: [
        SizedBox(width: 340, child: _buildThreadColumn()),
        const VerticalDivider(width: 1, thickness: 1),
        Expanded(
          child: _selectedThread == null
              ? _EmptyConversation(
                  onNewChat: () => _showNewChatDialog(context))
              : _buildChatPanel(),
        ),
      ],
    );
  }

  // ── Thread column ─────────────────────────────────────────────────────────

  Widget _buildThreadColumn() {
    return Container(
      color: kMsgBg,
      child: Column(
        children: [
          // ── Search + new chat ──────────────────────────────────────
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    height: 40,
                    decoration: BoxDecoration(
                      color: kInputBg,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: TextField(
                      controller: _searchCtrl,
                      style: AppText.bodySmall,
                      decoration: InputDecoration(
                        hintText: 'Search conversations…',
                        hintStyle: AppText.bodySmall
                            .copyWith(color: AppColors.textHint),
                        prefixIcon: const Icon(Icons.search,
                            size: 16, color: AppColors.textHint),
                        border: InputBorder.none,
                        contentPadding:
                            const EdgeInsets.symmetric(vertical: 10),
                        suffixIcon: _search.isNotEmpty
                            ? GestureDetector(
                                onTap: _searchCtrl.clear,
                                child: const Icon(Icons.close,
                                    size: 14,
                                    color: AppColors.textHint),
                              )
                            : null,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                GestureDetector(
                  onTap: () => _showNewChatDialog(context),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Icon(Icons.edit_outlined,
                        size: 18, color: Colors.white),
                  ),
                ),
              ],
            ),
          ),

          // ── Tabs ──────────────────────────────────────────────────
          Container(
            color: AppColors.surface,
            child: TabBar(
              controller: _tabCtrl,
              labelColor: AppColors.primary,
              unselectedLabelColor: AppColors.textSecondary,
              indicatorColor: AppColors.primary,
              indicatorWeight: 2.5,
              labelStyle: AppText.bodySmall
                  .copyWith(fontWeight: FontWeight.w700),
              tabs: const [Tab(text: 'All'), Tab(text: 'Unread')],
            ),
          ),

          // ── List ──────────────────────────────────────────────────
          Expanded(
            child: StreamBuilder<List<ChatThreadModel>>(
              stream: _messaging.streamEmployeeThreadsForUser(_myUid),
              builder: (context, snap) {
                if (snap.hasError) {
                  return Center(
                    child: Text('Error: ${snap.error}',
                        style: AppText.bodySmall
                            .copyWith(color: AppColors.error)),
                  );
                }
                var all = snap.data ?? const <ChatThreadModel>[];
                if (_search.isNotEmpty) {
                  all = all
                      .where((t) => t.lastMessage
                          .toLowerCase()
                          .contains(_search))
                      .toList();
                }

                final unreadList = all
                    .where((t) => (t.unreadCounts[_myUid] ?? 0) > 0)
                    .toList();

                if (all.isEmpty) {
                  return const Center(
                    child: Text('No conversations yet',
                        style: AppText.bodySmall),
                  );
                }

                return TabBarView(
                  controller: _tabCtrl,
                  children: [
                    _ThreadListView(
                        list: all, myUid: _myUid,
                        selectedId: _selectedThread?.id,
                        dateFmt: _dateFmt, onTap: _selectThread),
                    unreadList.isEmpty
                        ? const Center(
                            child: Text('No unread messages',
                                style: AppText.bodySmall))
                        : _ThreadListView(
                            list: unreadList, myUid: _myUid,
                            selectedId: _selectedThread?.id,
                            dateFmt: _dateFmt, onTap: _selectThread),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _selectThread(ChatThreadModel thread) async {
    setState(() => _selectedThread = thread);
    await _messaging.markEmployeeThreadRead(
        threadId: thread.id, userId: _myUid);
  }

  // ── Chat panel ────────────────────────────────────────────────────────────

  Widget _buildChatPanel() {
    final thread = _selectedThread!;
    final peerId = thread.participants
        .firstWhere((id) => id != _myUid, orElse: () => '');
    final isCompact = AppBreakpoints.of(context) != ScreenTier.expanded;

    return Column(
      children: [
        // Header
        FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          future: FirebaseFirestore.instance
              .collection('users').doc(peerId).get(),
          builder: (context, snap) {
            final user  = snap.data?.data();
            final name  = resolveName(user, peerId);
            final empId = (user?['employeeId'] ?? '').toString();
            final role  = (user?['role'] ?? '').toString();
            return ChatHeader(
              name:        name,
              employeeId:  empId,
              role:        role,
              avatarColor: roleColor(role),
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
                final messages = snap.data ?? const <ChatMessageModel>[];
                if (messages.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.chat_bubble_outline,
                            size: 48,
                            color: AppColors.textHint
                                .withValues(alpha: 0.4)),
                        const SizedBox(height: 12),
                        const Text('Start the conversation',
                            style: AppText.bodySmall),
                      ],
                    ),
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  itemCount: messages.length,
                  itemBuilder: (context, i) {
                    final msg  = messages[i];
                    final prev = i > 0 ? messages[i - 1] : null;
                    final showDate =
                        prev == null || !sameDay(prev.createdAt, msg.createdAt);
                    return Column(
                      children: [
                        if (showDate)
                          DateSeparator(date: msg.createdAt),
                        MessageBubble(
                          message:    msg,
                          mine:       msg.senderId == _myUid,
                          timeLabel:  _timeFmt.format(msg.createdAt),
                          peerId:     peerId,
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
          sending:    _sending,
          onSend:     _sendText,
          onAttach:   _sendMedia,
        ),
      ],
    );
  }

  // ── New Chat dialog ──────────────────────────────────────────────────────

  void _showNewChatDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (_) => _NewChatDialog(
        employeeIdCtrl: _employeeIdCtrl,
        targetUser:     _targetUser,
        lookupError:    _lookupError,
        creating:       _creating,
        onLookup:       _lookupEmployee,
        onStart:        _startOrOpenThread,
      ),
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
        final peerId = thread.participants
            .firstWhere((id) => id != myUid, orElse: () => '');
        final unread   = thread.unreadCounts[myUid] ?? 0;
        final selected = selectedId == thread.id;

        return FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          future: FirebaseFirestore.instance
              .collection('users').doc(peerId).get(),
          builder: (context, userSnap) {
            final user    = userSnap.data?.data();
            final name    = resolveName(user, peerId);
            final role    = (user?['role'] ?? '').toString();
            final preview = thread.lastMessage.isEmpty
                ? 'No messages yet'
                : thread.lastMessage;

            return ThreadTile(
              name:     name,
              role:     role,
              preview:  preview,
              time:     fmtTime(thread.updatedAt, dateFmt),
              unread:   unread,
              selected: selected,
              onTap:    () => onTap(thread),
            );
          },
        );
      },
    );
  }
}

// ─── Empty state ──────────────────────────────────────────────────────────────

class _EmptyConversation extends StatelessWidget {
  const _EmptyConversation({required this.onNewChat});
  final VoidCallback onNewChat;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.chat_bubble_outline_rounded,
                size: 36, color: AppColors.primary),
          ),
          const SizedBox(height: 16),
          const Text('Your Messages', style: AppText.h2),
          const SizedBox(height: 6),
          Text('Select a conversation or start a new one',
              style: AppText.bodySmall
                  .copyWith(color: AppColors.textSecondary)),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: onNewChat,
            icon: const Icon(Icons.edit_outlined, size: 16),
            label: const Text('New Conversation'),
          ),
        ],
      ),
    );
  }
}

// ─── New Chat dialog ──────────────────────────────────────────────────────────

class _NewChatDialog extends StatelessWidget {
  const _NewChatDialog({
    required this.employeeIdCtrl,
    required this.targetUser,
    required this.lookupError,
    required this.creating,
    required this.onLookup,
    required this.onStart,
  });

  final TextEditingController employeeIdCtrl;
  final Map<String, dynamic>? targetUser;
  final String?   lookupError;
  final bool      creating;
  final VoidCallback onLookup;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding:
          const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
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
                        child:
                            Text('New Conversation', style: AppText.h2)),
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
                      controller: employeeIdCtrl,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(
                        labelText: 'Employee ID',
                        hintText: 'Enter Employee ID to search',
                        prefixIcon:
                            Icon(Icons.badge_outlined, size: 18),
                      ),
                      onSubmitted: (_) => onLookup(),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: onLookup,
                            icon: const Icon(Icons.search, size: 16),
                            label: const Text('Search'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton.icon(
                            onPressed:
                                targetUser == null ? null : onStart,
                            icon: creating
                                ? const SizedBox(
                                    width: 14,
                                    height: 14,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white))
                                : const Icon(Icons.chat_outlined,
                                    size: 16),
                            label: const Text('Start Chat'),
                          ),
                        ),
                      ],
                    ),
                    if (targetUser != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.06),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                              color: AppColors.primary
                                  .withValues(alpha: 0.2)),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: AppColors.primary
                                    .withValues(alpha: 0.12),
                                shape: BoxShape.circle,
                              ),
                              child: Center(
                                child: Text(
                                  ((targetUser!['name'] ?? 'U')
                                          .toString()
                                          .isNotEmpty)
                                      ? (targetUser!['name'] as String)
                                          [0]
                                          .toUpperCase()
                                      : 'U',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.primary),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: [
                                Text(
                                  (targetUser!['name'] ?? '—')
                                      .toString(),
                                  style: AppText.body.copyWith(
                                      fontWeight: FontWeight.w700),
                                ),
                                Text(
                                  (targetUser!['role'] ?? '—')
                                      .toString(),
                                  style: AppText.label,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (lookupError != null) ...[
                      const SizedBox(height: 8),
                      Text(lookupError!,
                          style: AppText.bodySmall
                              .copyWith(color: AppColors.error)),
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
