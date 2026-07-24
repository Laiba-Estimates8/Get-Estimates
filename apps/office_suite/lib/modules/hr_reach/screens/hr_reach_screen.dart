import 'dart:math' as math;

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

const _kHrColor = Color(0xFF287D60);
const _kHrDeep = Color(0xFF0D493B);

class HrReachScreen extends StatefulWidget {
  const HrReachScreen({super.key, required this.role});
  final String role;

  @override
  State<HrReachScreen> createState() => _HrReachScreenState();
}

class _HrReachScreenState extends State<HrReachScreen>
    with TickerProviderStateMixin {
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
  late final AnimationController _ambientCtrl;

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
    _ambientCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    )..repeat();
  }

  @override
  void dispose() {
    _tabCtrl.removeListener(_handleTabChanged);
    _tabCtrl.dispose();
    _ambientCtrl.dispose();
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

        final content = compact
            ? Padding(
                padding: const EdgeInsets.all(12),
                child: _selected != null
                    ? _PremiumPanel(child: _buildChatPanel())
                    : _buildThreadColumn(compact: true),
              )
            : Row(
                children: [
                  SizedBox(width: 390, child: _buildThreadColumn()),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _PremiumPanel(
                      child: _selected == null
                          ? _buildEmptyState()
                          : _buildChatPanel(),
                    ),
                  ),
                ],
              );

        return AnimatedBuilder(
          animation: _ambientCtrl,
          builder: (context, child) => CustomPaint(
            painter: _HrWorkspacePainter(progress: _ambientCtrl.value),
            child: child,
          ),
          child: Container(
            padding: compact
                ? EdgeInsets.zero
                : const EdgeInsets.fromLTRB(18, 18, 18, 20),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFFEAF2F6), Color(0xFFF5FAF7)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
            child: content,
          ),
        );
      },
    );
  }

  // ── Thread column ─────────────────────────────────────────────────────────

  Widget _buildThreadColumn({bool compact = false}) {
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
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFD7E6DF)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x10206C52),
            blurRadius: 22,
            offset: Offset(0, 10),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          // Header
          AnimatedBuilder(
            animation: _ambientCtrl,
            builder: (context, child) => CustomPaint(
              painter: _HrHeaderPainter(progress: _ambientCtrl.value),
              child: child,
            ),
            child: Container(
              padding: EdgeInsets.fromLTRB(20, compact ? 18 : 20, 16, 18),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [_kHrDeep, Color(0xFF2F8B69)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.18),
                      ),
                    ),
                    child: const Icon(
                      Icons.support_agent_outlined,
                      size: 25,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _isHr ? 'HR Request Inbox' : 'Reach HR',
                          style: AppText.h3.copyWith(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _isHr
                              ? 'Claim, reply, and close support requests'
                              : 'Private support from your HR team',
                          style: AppText.label.copyWith(
                            color: const Color(0xFFD7EEE5),
                            letterSpacing: 0,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (!_isHr && _messaging.canCreateReachHr(widget.role))
                    Tooltip(
                      message: 'New HR request',
                      child: _IconActionButton(
                        icon: Icons.add_rounded,
                        onTap: _newHrRequest,
                      ),
                    ),
                ],
              ),
            ),
          ),

          // Tabs
          Container(
            margin: const EdgeInsets.fromLTRB(14, 13, 14, 8),
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: const Color(0xFFF0F6F3),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFDCE8E3)),
            ),
            child: TabBar(
              controller: _tabCtrl,
              dividerColor: Colors.transparent,
              indicatorSize: TabBarIndicatorSize.tab,
              indicator: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(7),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x10206C52),
                    blurRadius: 8,
                    offset: Offset(0, 3),
                  ),
                ],
              ),
              labelColor: _kHrDeep,
              unselectedLabelColor: AppColors.textSecondary,
              isScrollable: false,
              labelStyle: AppText.bodySmall.copyWith(
                fontWeight: FontWeight.w800,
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
                      return _ThreadEmptyState(
                        closed: (!_isHr && idx == 1) || (_isHr && idx == 2),
                        canCreate:
                            !_isHr &&
                            idx == 0 &&
                            _messaging.canCreateReachHr(widget.role),
                        onCreate: _newHrRequest,
                      );
                    }
                    return ListView.builder(
                      padding: const EdgeInsets.fromLTRB(12, 4, 12, 14),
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

                        return _AnimatedThreadShell(
                          index: i,
                          child: ThreadTile(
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
                          ),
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
    return _HrWelcomeState(
      isHr: _isHr,
      canCreate: !_isHr && _messaging.canCreateReachHr(widget.role),
      onCreate: _newHrRequest,
    );
  }
}

class PremiumPanelLegacyUnused extends StatelessWidget {
  const PremiumPanelLegacyUnused({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.9)),
        boxShadow: AppShadow.modal,
      ),
      child: child,
    );
  }
}

class HrWorkspacePainterLegacyUnused extends CustomPainter {
  const HrWorkspacePainterLegacyUnused({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..color = _kHrColor.withValues(alpha: 0.08);
    final drift = math.sin(progress * math.pi * 2) * 10;

    canvas.drawCircle(Offset(size.width - 120 + drift, 90), 88, paint);
    canvas.drawCircle(Offset(84, size.height - 80 - drift), 118, paint);

    final linePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = _kHrDeep.withValues(alpha: 0.045);
    final path = Path()
      ..moveTo(size.width * 0.52, 0)
      ..quadraticBezierTo(
        size.width * 0.68,
        size.height * 0.16 + drift,
        size.width,
        size.height * 0.18,
      );
    canvas.drawPath(path, linePaint);
  }

  @override
  bool shouldRepaint(covariant HrWorkspacePainterLegacyUnused oldDelegate) {
    return oldDelegate.progress != progress;
  }
}

// ─── HR Status chip ───────────────────────────────────────────────────────────

class _PremiumPanel extends StatelessWidget {
  const _PremiumPanel({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFD7E6DF)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x12206C52),
            blurRadius: 28,
            offset: Offset(0, 14),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}

class _IconActionButton extends StatefulWidget {
  const _IconActionButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  State<_IconActionButton> createState() => _IconActionButtonState();
}

class _IconActionButtonState extends State<_IconActionButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _hovered ? 1.06 : 1,
          duration: AppDuration.fast,
          child: Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x26000000),
                  blurRadius: 12,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Icon(widget.icon, size: 21, color: _kHrDeep),
          ),
        ),
      ),
    );
  }
}

class _AnimatedThreadShell extends StatefulWidget {
  const _AnimatedThreadShell({required this.index, required this.child});

  final int index;
  final Widget child;

  @override
  State<_AnimatedThreadShell> createState() => _AnimatedThreadShellState();
}

class _AnimatedThreadShellState extends State<_AnimatedThreadShell>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;
  late final Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 360),
    );
    _opacity = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.08),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));
    Future.delayed(
      Duration(milliseconds: (widget.index * 35).clamp(0, 220)),
      () {
        if (mounted) _controller.forward();
      },
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacity,
      child: SlideTransition(position: _slide, child: widget.child),
    );
  }
}

class _HrWorkspacePainter extends CustomPainter {
  const _HrWorkspacePainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..color = _kHrColor.withValues(alpha: 0.07);
    final y = 86 + math.sin(progress * math.pi * 2) * 10;
    canvas.drawCircle(Offset(size.width - 120, y), 96, paint);
    canvas.drawCircle(Offset(size.width - 120, y), 44, paint);
    canvas.drawCircle(Offset(24, size.height - 72), 128, paint);
  }

  @override
  bool shouldRepaint(_HrWorkspacePainter oldDelegate) =>
      oldDelegate.progress != progress;
}

class _HrHeaderPainter extends CustomPainter {
  const _HrHeaderPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = Colors.white.withValues(alpha: 0.09);
    final glow = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..color = Colors.white.withValues(alpha: 0.22);

    canvas.drawCircle(Offset(size.width - 40, -10), 86, ring);
    canvas.drawCircle(Offset(size.width - 40, -10), 42, ring);

    final path = Path()
      ..moveTo(size.width * 0.58, size.height * 0.25)
      ..lineTo(size.width * 0.78, size.height * 0.25)
      ..quadraticBezierTo(
        size.width * 0.88,
        size.height * 0.25,
        size.width * 0.88,
        size.height * 0.68,
      );
    canvas.drawPath(path, ring);

    final metric = path.computeMetrics().first;
    final distance = metric.length * progress;
    canvas.drawPath(
      metric.extractPath(
        math.max(0, distance - 42),
        math.min(metric.length, distance),
      ),
      glow,
    );
  }

  @override
  bool shouldRepaint(_HrHeaderPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

class _ThreadEmptyState extends StatefulWidget {
  const _ThreadEmptyState({
    required this.closed,
    required this.canCreate,
    required this.onCreate,
  });

  final bool closed;
  final bool canCreate;
  final VoidCallback onCreate;

  @override
  State<_ThreadEmptyState> createState() => _ThreadEmptyStateState();
}

class _ThreadEmptyStateState extends State<_ThreadEmptyState>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.closed ? 'No closed requests' : 'No HR requests';
    final subtitle = widget.closed
        ? 'Resolved conversations will appear here.'
        : 'New support conversations will appear here.';
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(0, -3 * _controller.value),
          child: child,
        );
      },
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
            boxShadow: AppShadow.card,
          ),
          child: Column(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: _kHrColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Icon(
                  widget.closed
                      ? Icons.verified_outlined
                      : Icons.support_agent_outlined,
                  color: _kHrColor,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                title,
                textAlign: TextAlign.center,
                style: AppText.h3.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: AppText.bodySmall,
              ),
              if (widget.canCreate) ...[
                const SizedBox(height: 14),
                FilledButton.icon(
                  onPressed: widget.onCreate,
                  icon: const Icon(Icons.add, size: 16),
                  label: const Text('New HR Request'),
                  style: FilledButton.styleFrom(backgroundColor: _kHrColor),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _HrWelcomeState extends StatefulWidget {
  const _HrWelcomeState({
    required this.isHr,
    required this.canCreate,
    required this.onCreate,
  });

  final bool isHr;
  final bool canCreate;
  final VoidCallback onCreate;

  @override
  State<_HrWelcomeState> createState() => _HrWelcomeStateState();
}

class _HrWelcomeStateState extends State<_HrWelcomeState>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFFF8FCFA), Color(0xFFEAF5F1)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Center(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            return Transform.translate(
              offset: Offset(0, -4 * _controller.value),
              child: child,
            );
          },
          child: Container(
            width: 560,
            margin: const EdgeInsets.all(24),
            padding: const EdgeInsets.all(30),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: _kHrColor.withValues(alpha: 0.14)),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x18206C52),
                  blurRadius: 34,
                  offset: Offset(0, 18),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 112,
                      height: 112,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _kHrColor.withValues(alpha: 0.06),
                      ),
                    ),
                    Container(
                      width: 78,
                      height: 78,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFE5F8EF), Color(0xFFD6F0E8)],
                        ),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: _kHrColor.withValues(alpha: 0.14),
                        ),
                      ),
                      child: const Icon(
                        Icons.support_agent_outlined,
                        color: _kHrColor,
                        size: 40,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Text(
                  widget.isHr ? 'HR Support Desk' : 'Reach HR',
                  style: AppText.h1.copyWith(fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 8),
                Text(
                  widget.isHr
                      ? 'Select an employee request to claim, reply, or close.'
                      : 'Start a private support request or select an existing conversation.',
                  textAlign: TextAlign.center,
                  style: AppText.body.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 18),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: const [
                    _HrWelcomePill(icon: Icons.lock_outline, label: 'Private'),
                    _HrWelcomePill(
                      icon: Icons.bolt_outlined,
                      label: 'Fast support',
                    ),
                    _HrWelcomePill(
                      icon: Icons.forum_outlined,
                      label: 'Threaded replies',
                    ),
                  ],
                ),
                if (widget.canCreate) ...[
                  const SizedBox(height: 22),
                  FilledButton.icon(
                    onPressed: widget.onCreate,
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('New HR Request'),
                    style: FilledButton.styleFrom(
                      backgroundColor: _kHrColor,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 22,
                        vertical: 14,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HrWelcomePill extends StatelessWidget {
  const _HrWelcomePill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: _kHrColor.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: _kHrColor),
          const SizedBox(width: 6),
          Text(
            label,
            style: AppText.label.copyWith(
              color: _kHrDeep,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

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
