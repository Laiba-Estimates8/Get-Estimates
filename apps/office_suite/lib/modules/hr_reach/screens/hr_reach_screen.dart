import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:office_suite/models/chat_models.dart';
import 'package:office_suite/core/logging/office_suite_logger.dart';
import 'package:office_suite/services/auth_service.dart';
import 'package:office_suite/services/messaging_service.dart';
import 'package:office_suite/theme/app_theme.dart';
import 'package:office_suite/theme/breakpoints.dart';
import 'package:office_suite/modules/messaging/widgets/chat_ui.dart';
import 'package:intl/intl.dart';

const _kHrColor = Color(0xFF7C3AED);

class HrReachScreen extends StatefulWidget {
  const HrReachScreen({super.key, required this.role});
  final String role;

  @override
  State<HrReachScreen> createState() => _HrReachScreenState();
}

class _HrReachScreenState extends State<HrReachScreen>
    with SingleTickerProviderStateMixin {
  final _messaging = MessagingService();
  final _auth = AuthService();
  final _messageCtrl = TextEditingController();

  bool _sending = false;
  ChatThreadModel? _selected;

  late TabController _tabCtrl;
  final _dateFmt = DateFormat('d MMM');
  final _timeFmt = DateFormat('hh:mm a');
  String _streamUid = '';
  Stream<List<ChatThreadModel>>? _openHrStream;
  Stream<List<ChatThreadModel>>? _assignedHrStream;
  Stream<List<ChatThreadModel>>? _closedHrStream;
  Stream<List<ChatThreadModel>>? _requesterStream;

  String get _uid => _auth.currentUser?.uid ?? '';
  bool get _isHr => widget.role.trim().toLowerCase() == 'hr';

  ChatThreadModel? _threadById(
    List<ChatThreadModel> threads,
    String? threadId,
  ) {
    if (threadId == null || threadId.isEmpty) return null;
    for (final thread in threads) {
      if (thread.id == threadId) return thread;
    }
    return null;
  }

  bool _threadStateChanged(ChatThreadModel current, ChatThreadModel latest) {
    return current.assignedHrId != latest.assignedHrId ||
        current.assignedHrName != latest.assignedHrName ||
        current.status != latest.status ||
        current.lastMessage != latest.lastMessage ||
        current.unreadHr != latest.unreadHr ||
        current.unreadRequester != latest.unreadRequester;
  }

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: _isHr ? 3 : 2, vsync: this);
    _tabCtrl.addListener(_handleTabChanged);
  }

  @override
  void dispose() {
    _tabCtrl.removeListener(_handleTabChanged);
    _tabCtrl.dispose();
    _messageCtrl.dispose();
    super.dispose();
  }

  void _handleTabChanged() {
    if (!mounted || _tabCtrl.indexIsChanging) return;
    OfficeSuiteLogger.hr(
      'HrReachScreen tab changed uid=$_uid role=${widget.role} isHr=$_isHr tab=${_tabCtrl.index}',
    );
    setState(() {});
  }

  void _ensureInboxStreams() {
    final uid = _uid.trim();
    if (uid.isEmpty || _streamUid == uid) return;
    _streamUid = uid;
    OfficeSuiteLogger.hr(
      'HrReachScreen init streams uid=$uid role=${widget.role} isHr=$_isHr',
    );
    _openHrStream = _messaging.streamOpenHrInboxForHr(uid);
    _assignedHrStream = _messaging.streamAssignedHrThreadsForHr(uid);
    _closedHrStream = _messaging.streamClosedHrThreadsForHr(uid);
    _requesterStream = _messaging.streamHrThreadsForRequester(uid);
  }

  // ── Actions ──────────────────────────────────────────────────────────────

  Future<void> _newHrRequest() async {
    final traceId = OfficeSuiteLogger.ensureTraceId('hr');
    OfficeSuiteLogger.uiAction(
      'hr_request_dialog_open',
      feature: 'hr',
      route: '/hr-reach',
      uid: _uid,
      fields: <String, Object?>{'role': widget.role, 'traceId': traceId},
    );
    OfficeSuiteLogger.hr(
      'HrReachScreen new request dialog uid=$_uid role=${widget.role}',
      fields: <String, Object?>{'traceId': traceId},
    );
    final ctrl = TextEditingController();
    var submitting = false;
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 24,
            vertical: 40,
          ),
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
                          child: Text('Reach HR', style: AppText.h2),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: submitting
                              ? null
                              : () => Navigator.pop(ctx),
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
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: _kHrColor.withValues(alpha: 0.06),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: _kHrColor.withValues(alpha: 0.2),
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.support_agent_outlined,
                                color: _kHrColor,
                                size: 20,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Your request will be seen by the HR team and assigned to an HR representative.',
                                  style: AppText.bodySmall.copyWith(
                                    color: _kHrColor,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          controller: ctrl,
                          maxLines: 5,
                          enabled: !submitting,
                          decoration: const InputDecoration(
                            labelText: 'Your Message',
                            hintText: 'Describe your HR request…',
                            alignLabelWithHint: true,
                          ),
                        ),
                        const SizedBox(height: 14),
                        FilledButton.icon(
                          onPressed: submitting
                              ? null
                              : () async {
                                  final text = ctrl.text.trim();
                                  if (text.isEmpty) return;
                                  setDialogState(() => submitting = true);
                                  try {
                                    OfficeSuiteLogger.uiAction(
                                      'hr_request_submit_tap',
                                      feature: 'hr',
                                      route: '/hr-reach',
                                      uid: _uid,
                                      fields: <String, Object?>{
                                        'messageLength': text.length,
                                        'traceId': traceId,
                                      },
                                    );
                                    OfficeSuiteLogger.firestore(
                                      'users/$_uid get for HR request creator name',
                                      fields: <String, Object?>{
                                        'traceId': traceId,
                                      },
                                    );
                                    final user = await FirebaseFirestore
                                        .instance
                                        .collection('users')
                                        .doc(_uid)
                                        .get();
                                    await _messaging.createHrThread(
                                      requesterId: _uid,
                                      requesterRole: widget.role,
                                      requesterName:
                                          (user.data()?['name'] ?? _uid)
                                              .toString(),
                                      firstMessage: text,
                                      traceId: traceId,
                                    );
                                    if (ctx.mounted) Navigator.pop(ctx);
                                  } catch (e) {
                                    if (ctx.mounted) {
                                      ScaffoldMessenger.of(ctx).showSnackBar(
                                        SnackBar(content: Text('$e')),
                                      );
                                    }
                                    if (ctx.mounted) {
                                      setDialogState(() => submitting = false);
                                    }
                                  }
                                },
                          icon: submitting
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.send_rounded, size: 16),
                          label: Text(
                            submitting ? 'Submitting…' : 'Submit Request',
                          ),
                          style: FilledButton.styleFrom(
                            backgroundColor: _kHrColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _claim(ChatThreadModel thread) async {
    final traceId = OfficeSuiteLogger.ensureTraceId('hr');
    try {
      OfficeSuiteLogger.uiAction(
        'hr_thread_claim_tap',
        feature: 'hr',
        route: '/hr-reach',
        uid: _uid,
        fields: <String, Object?>{
          'threadId': thread.id,
          'status': thread.status?.name,
          'traceId': traceId,
        },
      );
      OfficeSuiteLogger.hr(
        'HrReachScreen claim start threadId=${thread.id} uid=$_uid status=${thread.status} assignedHrId=${thread.assignedHrId}',
        fields: <String, Object?>{'traceId': traceId},
      );
      OfficeSuiteLogger.firestore(
        'users/$_uid get for HR claim name threadId=${thread.id}',
        fields: <String, Object?>{'traceId': traceId},
      );
      final user = await FirebaseFirestore.instance
          .collection('users')
          .doc(_uid)
          .get();
      final hrName = (user.data()?['name'] ?? _uid).toString();
      await _messaging.claimHrThread(
        threadId: thread.id,
        hrId: _uid,
        hrName: hrName,
        traceId: traceId,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  Future<void> _close(ChatThreadModel thread) async {
    final traceId = OfficeSuiteLogger.ensureTraceId('hr');
    try {
      OfficeSuiteLogger.uiAction(
        'hr_thread_close_tap',
        feature: 'hr',
        route: '/hr-reach',
        uid: _uid,
        fields: <String, Object?>{
          'threadId': thread.id,
          'status': thread.status?.name,
          'assignedHrId': thread.assignedHrId,
          'traceId': traceId,
        },
      );
      OfficeSuiteLogger.hr(
        'HrReachScreen close start threadId=${thread.id} uid=$_uid assignedHrId=${thread.assignedHrId} status=${thread.status}',
        fields: <String, Object?>{'traceId': traceId},
      );
      await _messaging.closeHrThread(
        threadId: thread.id,
        hrId: _uid,
        traceId: traceId,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Thread closed')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  Future<void> _sendText() async {
    final thread = _selected;
    if (thread == null || _sending) return;
    final text = _messageCtrl.text.trim();
    if (text.isEmpty) return;
    final traceId = OfficeSuiteLogger.ensureTraceId('hr');
    OfficeSuiteLogger.uiAction(
      'hr_send_text_tap',
      feature: 'hr',
      route: '/hr-reach',
      uid: _uid,
      fields: <String, Object?>{
        'threadId': thread.id,
        'length': text.length,
        'traceId': traceId,
      },
    );
    OfficeSuiteLogger.hr(
      'HrReachScreen sendText threadId=${thread.id} uid=$_uid role=${widget.role} length=${text.length}',
      fields: <String, Object?>{'traceId': traceId},
    );
    setState(() => _sending = true);
    try {
      await _messaging.sendHrText(
        threadId: thread.id,
        senderId: _uid,
        senderRole: widget.role,
        text: text,
        traceId: traceId,
      );
      _messageCtrl.clear();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _sendMedia() async {
    final thread = _selected;
    if (thread == null || _sending) return;
    final traceId = OfficeSuiteLogger.ensureTraceId('hr');
    OfficeSuiteLogger.uiAction(
      'hr_pick_media_tap',
      feature: 'hr',
      route: '/hr-reach',
      uid: _uid,
      fields: <String, Object?>{'threadId': thread.id, 'traceId': traceId},
    );
    OfficeSuiteLogger.hr(
      'HrReachScreen pick media threadId=${thread.id} uid=$_uid role=${widget.role}',
      fields: <String, Object?>{'traceId': traceId},
    );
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
    if (bytes.length > MessagingService.maxMediaBytes) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('File exceeds 10MB limit.')));
      return;
    }
    final ext = (file.extension ?? '').toLowerCase();
    final isVideo = {'mp4', 'mov', 'webm'}.contains(ext);
    final mime = isVideo ? 'video/$ext' : 'image/$ext';
    OfficeSuiteLogger.uiAction(
      'hr_send_media_tap',
      feature: 'hr',
      route: '/hr-reach',
      uid: _uid,
      fields: <String, Object?>{
        'threadId': thread.id,
        'fileName': file.name,
        'mimeType': mime,
        'bytes': bytes.length,
        'traceId': traceId,
      },
    );
    setState(() => _sending = true);
    try {
      await _messaging.sendHrMedia(
        threadId: thread.id,
        senderId: _uid,
        senderRole: widget.role,
        bytes: bytes,
        fileName: file.name,
        mimeType: mime,
        traceId: traceId,
      );
    } catch (e) {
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
      'hr_reach_screen_build role=${widget.role} uid=$_uid selectedThread=${_selected?.id} isHr=$_isHr',
    );
    return StreamBuilder<Object?>(
      stream: _auth.authStateChanges,
      builder: (context, authSnap) {
        if (_uid.trim().isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }

        final compact = AppBreakpoints.of(context) != ScreenTier.expanded;

        if (compact) {
          return _selected != null ? _buildChatPanel() : _buildThreadColumn();
        }
        return Row(
          children: [
            SizedBox(width: 340, child: _buildThreadColumn()),
            const VerticalDivider(width: 1, thickness: 1),
            Expanded(
              child: _selected == null ? _buildEmptyState() : _buildChatPanel(),
            ),
          ],
        );
      },
    );
  }

  // ── Thread column ─────────────────────────────────────────────────────────

  Widget _buildThreadColumn() {
    _ensureInboxStreams();
    final selectedTab = _tabCtrl.index;
    final streamLabel = _isHr
        ? switch (selectedTab) {
            0 => 'open',
            1 => 'assigned',
            2 => 'closed',
            _ => 'open',
          }
        : 'requester';
    OfficeSuiteLogger.hr(
      'HrReachScreen buildThreadColumn uid=$_uid role=${widget.role} isHr=$_isHr '
      'tab=$selectedTab stream=$streamLabel selectedThread=${_selected?.id}',
    );
    final stream = _isHr
        ? switch (selectedTab) {
            0 => _openHrStream ?? _messaging.streamOpenHrInboxForHr(_uid),
            1 =>
              _assignedHrStream ??
                  _messaging.streamAssignedHrThreadsForHr(_uid),
            2 => _closedHrStream ?? _messaging.streamClosedHrThreadsForHr(_uid),
            _ => _openHrStream ?? _messaging.streamOpenHrInboxForHr(_uid),
          }
        : _requesterStream ?? _messaging.streamHrThreadsForRequester(_uid);

    return Container(
      color: kMsgBg,
      child: Column(
        children: [
          // Header
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: _kHrColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.support_agent_outlined,
                    size: 18,
                    color: _kHrColor,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _isHr ? 'HR Request Inbox' : 'Reach HR',
                        style: AppText.h3,
                      ),
                      Text(
                        _isHr
                            ? 'Employee support requests'
                            : 'Contact HR for support',
                        style: AppText.label.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (!_isHr && _messaging.canCreateReachHr(widget.role))
                  GestureDetector(
                    onTap: _newHrRequest,
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: _kHrColor,
                        borderRadius: BorderRadius.circular(19),
                      ),
                      child: const Icon(
                        Icons.add,
                        size: 18,
                        color: Colors.white,
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // Tabs
          Container(
            color: AppColors.surface,
            child: TabBar(
              controller: _tabCtrl,
              labelColor: _kHrColor,
              unselectedLabelColor: AppColors.textSecondary,
              indicatorColor: _kHrColor,
              indicatorWeight: 2.5,
              isScrollable: true,
              labelStyle: AppText.bodySmall.copyWith(
                fontWeight: FontWeight.w700,
              ),
              tabs: _isHr
                  ? const [
                      Tab(text: 'Inbox'),
                      Tab(text: 'Active'),
                      Tab(text: 'Closed'),
                    ]
                  : const [Tab(text: 'My Requests'), Tab(text: 'Closed')],
            ),
          ),

          // List
          Expanded(
            child: StreamBuilder<List<ChatThreadModel>>(
              stream: stream,
              builder: (context, snap) {
                if (snap.hasError) {
                  OfficeSuiteLogger.hr(
                    'HrReachScreen thread column stream error uid=$_uid role=${widget.role} error=${snap.error}',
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
                  OfficeSuiteLogger.hr(
                    'HrReachScreen thread column waiting uid=$_uid role=${widget.role} isHr=$_isHr tab=${_tabCtrl.index}',
                  );
                  return const Center(child: CircularProgressIndicator());
                }
                final all = snap.data ?? const <ChatThreadModel>[];
                OfficeSuiteLogger.hr(
                  'HrReachScreen thread column snapshot uid=$_uid role=${widget.role} docs=${all.length} isHr=$_isHr tab=${_tabCtrl.index}',
                );
                final latestSelected = _threadById(all, _selected?.id);
                if (latestSelected != null &&
                    _selected != null &&
                    _threadStateChanged(_selected!, latestSelected)) {
                  OfficeSuiteLogger.hr(
                    'HrReachScreen sync selected thread threadId=${latestSelected.id} '
                    'assignedHrId=${latestSelected.assignedHrId} '
                    'status=${latestSelected.status} '
                    'lastMessage=${latestSelected.lastMessage}',
                  );
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (!mounted) return;
                    setState(() => _selected = latestSelected);
                  });
                }

                List<ChatThreadModel> tabData(int i) {
                  if (_isHr) {
                    switch (i) {
                      case 0:
                        return all;
                      case 1:
                        return all;
                      case 2:
                        return all;
                    }
                  } else {
                    switch (i) {
                      case 0:
                        return all
                            .where((t) => t.status != HrThreadStatus.closed)
                            .toList();
                      case 1:
                        return all
                            .where((t) => t.status == HrThreadStatus.closed)
                            .toList();
                    }
                  }
                  return all;
                }

                final count = _isHr ? 3 : 2;
                return TabBarView(
                  controller: _tabCtrl,
                  children: List.generate(count, (idx) {
                    final items = tabData(idx);
                    if (items.isEmpty) {
                      return const Center(
                        child: Text('No threads', style: AppText.bodySmall),
                      );
                    }
                    return ListView.builder(
                      itemCount: items.length,
                      itemBuilder: (context, i) {
                        final t = items[i];
                        final claimedByOther =
                            _isHr &&
                            t.assignedHrId != null &&
                            t.assignedHrId != _uid;

                        final title = _isHr
                            ? (t.requesterName?.isNotEmpty == true
                                  ? t.requesterName!
                                  : t.requesterId ?? 'Employee')
                            : (t.assignedHrName?.isNotEmpty == true
                                  ? 'HR: ${t.assignedHrName}'
                                  : 'Awaiting Assignment');
                        final role = _isHr ? (t.requesterRole ?? '') : 'hr';
                        final unread = _isHr ? t.unreadHr : t.unreadRequester;
                        final preview = t.status == HrThreadStatus.closed
                            ? 'Thread closed'
                            : (t.lastMessage.isEmpty
                                  ? 'No messages'
                                  : t.lastMessage);

                        Widget? trailingWidget;
                        if (_isHr &&
                            !claimedByOther &&
                            t.assignedHrId == null &&
                            t.status != HrThreadStatus.closed) {
                          trailingWidget = GestureDetector(
                            onTap: () => _claim(t),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: _kHrColor.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                'Claim',
                                style: AppText.label.copyWith(
                                  color: _kHrColor,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          );
                        } else {
                          trailingWidget = _HrStatusChip(
                            status: t.status,
                            small: true,
                          );
                        }

                        return ThreadTile(
                          name: title,
                          role: role,
                          preview: preview,
                          time: fmtTime(t.updatedAt, _dateFmt),
                          unread: unread,
                          selected: _selected?.id == t.id,
                          trailing: trailingWidget,
                          onTap: claimedByOther
                              ? () {}
                              : () async {
                                  OfficeSuiteLogger.hr(
                                    'HrReachScreen thread tap threadId=${t.id} uid=$_uid tab=$idx '
                                    'status=${t.status} assignedHrId=${t.assignedHrId} unreadHr=${t.unreadHr} unreadRequester=${t.unreadRequester}',
                                  );
                                  setState(() => _selected = t);
                                  await _messaging.markHrThreadRead(
                                    threadId: t.id,
                                    isHr: _isHr,
                                    userId: _uid,
                                  );
                                },
                        );
                      },
                    );
                  }),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ── Chat panel ────────────────────────────────────────────────────────────

  Widget _buildChatPanel() {
    final thread = _selected!;
    final isAssignedHr = _isHr && thread.assignedHrId == _uid;
    final canWrite =
        thread.status != HrThreadStatus.closed && (!_isHr || isAssignedHr);
    OfficeSuiteLogger.hr(
      'HrReachScreen chat panel threadId=${thread.id} uid=$_uid role=${widget.role} '
      'assignedHrId=${thread.assignedHrId} isAssignedHr=$isAssignedHr '
      'status=${thread.status} canWrite=$canWrite',
    );
    final isCompact = AppBreakpoints.of(context) != ScreenTier.expanded;

    final displayName = _isHr
        ? (thread.requesterName?.isNotEmpty == true
              ? thread.requesterName!
              : thread.requesterId ?? 'Employee')
        : (thread.assignedHrName?.isNotEmpty == true
              ? thread.assignedHrName!
              : 'HR Team');
    final displayRole = _isHr ? (thread.requesterRole ?? '') : 'hr';

    final trailingActions = <Widget>[
      if (_isHr && isAssignedHr && thread.status != HrThreadStatus.closed)
        GestureDetector(
          onTap: () => _close(thread),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.success.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: AppColors.success.withValues(alpha: 0.3),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.check_circle_outline,
                  size: 14,
                  color: AppColors.success,
                ),
                const SizedBox(width: 4),
                Text(
                  'Close',
                  style: AppText.bodySmall.copyWith(color: AppColors.success),
                ),
              ],
            ),
          ),
        ),
      const SizedBox(width: 6),
      _HrStatusChip(status: thread.status),
    ];

    return Column(
      children: [
        ChatHeader(
          name: displayName,
          employeeId: _isHr ? (thread.requesterRole ?? '') : 'Human Resources',
          role: displayRole,
          avatarColor: roleColor(displayRole),
          onBack: isCompact ? () => setState(() => _selected = null) : null,
          trailing: trailingActions,
        ),
        Expanded(
          child: Container(
            color: kMsgBg,
            child: StreamBuilder<List<ChatMessageModel>>(
              stream: _messaging.streamHrMessages(thread.id),
              builder: (context, snap) {
                if (snap.hasError) {
                  OfficeSuiteLogger.hr(
                    'HrReachScreen message stream error threadId=${thread.id} uid=$_uid role=${widget.role} error=${snap.error}',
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
                OfficeSuiteLogger.hr(
                  'HrReachScreen message snapshot threadId=${thread.id} uid=$_uid docs=${messages.length}',
                );
                if (messages.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.support_agent_outlined,
                          size: 48,
                          color: AppColors.textHint.withValues(alpha: 0.4),
                        ),
                        const SizedBox(height: 12),
                        const Text('No messages yet', style: AppText.bodySmall),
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
                    final isHrMsg = msg.senderRole.toLowerCase() == 'hr';
                    return Column(
                      children: [
                        if (showDate) DateSeparator(date: msg.createdAt),
                        MessageBubble(
                          message: msg,
                          mine: msg.senderId == _uid,
                          timeLabel: _timeFmt.format(msg.createdAt),
                          peerAvatarColor: isHrMsg
                              ? _kHrColor
                              : AppColors.primary,
                          peerAvatarIcon: isHrMsg
                              ? Icons.support_agent
                              : Icons.person,
                        ),
                      ],
                    );
                  },
                );
              },
            ),
          ),
        ),
        if (!canWrite)
          Container(
            width: double.infinity,
            color: AppColors.warningSurface,
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
            child: Row(
              children: [
                const Icon(
                  Icons.lock_outline,
                  size: 14,
                  color: AppColors.warning,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    thread.status == HrThreadStatus.closed
                        ? 'This HR thread is closed.'
                        : 'Only the assigned HR can respond.',
                    style: AppText.bodySmall.copyWith(color: AppColors.warning),
                  ),
                ),
              ],
            ),
          ),
        ChatInputBar(
          controller: _messageCtrl,
          sending: _sending || !canWrite,
          onSend: canWrite ? _sendText : () {},
          onAttach: canWrite ? _sendMedia : () {},
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: _kHrColor.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.support_agent_outlined,
              size: 36,
              color: _kHrColor,
            ),
          ),
          const SizedBox(height: 16),
          Text(_isHr ? 'HR Request Inbox' : 'Reach HR', style: AppText.h2),
          const SizedBox(height: 6),
          Text(
            _isHr
                ? 'Select a request to respond'
                : 'Submit a request or select a thread',
            style: AppText.bodySmall.copyWith(color: AppColors.textSecondary),
          ),
          if (!_isHr && _messaging.canCreateReachHr(widget.role)) ...[
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _newHrRequest,
              icon: const Icon(Icons.add, size: 16),
              label: const Text('New HR Request'),
              style: FilledButton.styleFrom(backgroundColor: _kHrColor),
            ),
          ],
        ],
      ),
    );
  }
}

// ─── HR Status chip ───────────────────────────────────────────────────────────

class _HrStatusChip extends StatelessWidget {
  const _HrStatusChip({required this.status, this.small = false});
  final HrThreadStatus? status;
  final bool small;

  @override
  Widget build(BuildContext context) {
    Color color;
    String label;
    switch (status) {
      case HrThreadStatus.open:
        color = AppColors.info;
        label = 'Open';
        break;
      case HrThreadStatus.claimed:
        color = AppColors.warning;
        label = 'Active';
        break;
      case HrThreadStatus.closed:
        color = AppColors.textHint;
        label = 'Closed';
        break;
      default:
        color = AppColors.textHint;
        label = '—';
    }
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: small ? 6 : 8,
        vertical: small ? 2 : 4,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: (small ? AppText.label : AppText.bodySmall).copyWith(
          color: color,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
