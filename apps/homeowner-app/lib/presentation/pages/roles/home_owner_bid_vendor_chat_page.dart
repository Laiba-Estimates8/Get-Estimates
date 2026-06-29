import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:app/core/home_owner/bid_chat_image_encode.dart';
import 'package:app/core/home_owner/bid_chat_incoming_feedback.dart';
import 'package:app/core/home_owner/homeowner_messaging_center.dart';
import 'package:app/core/navigation/route_args.dart';
import 'package:app/core/services/app_error_monitoring.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/presentation/widgets/home_owner_marketplace_estimate_price_card.dart'
    show bidProjectEstimatedAmountPkr;
import 'package:app/presentation/widgets/app_message_popup.dart';
import 'package:app/presentation/widgets/responsive_page.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:error_monitoring_sdk/error_monitoring_sdk.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

class HomeOwnerBidVendorChatPage extends StatefulWidget {
  const HomeOwnerBidVendorChatPage({super.key});

  static const _designWidth = 375.0;
  static const _designHeight = 812.0;

  @override
  State<HomeOwnerBidVendorChatPage> createState() =>
      _HomeOwnerBidVendorChatPageState();
}

class _HomeOwnerBidVendorChatPageState
    extends State<HomeOwnerBidVendorChatPage> {
  static const _designWidth = HomeOwnerBidVendorChatPage._designWidth;
  static const _designHeight = HomeOwnerBidVendorChatPage._designHeight;

  static final _pkrFmt = NumberFormat('#,##0');

  final TextEditingController _controller = TextEditingController();
  final ScrollController _scroll = ScrollController();

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _sub;
  List<QueryDocumentSnapshot<Map<String, dynamic>>> _messages = [];

  bool _routeParsed = false;
  bool _primed = false;
  String _bidProjectId = '';
  String _vendorId = '';
  String _peerTitle = 'Chat';

  /// Collapse the proposal summary card (chevron); stays off until expanded again.
  bool _proposalCardCollapsed = false;

  bool _busyImage = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_routeParsed) return;
    _routeParsed = true;
    final a = RouteArgs.fromContext(context);
    _bidProjectId = RouteArgs.string(a, 'bidProjectId') ?? '';
    _vendorId = RouteArgs.string(a, 'vendorId') ?? '';
    _peerTitle = RouteArgs.string(a, 'peerTitle') ?? 'Chat';
    HomeownerMessagingCenter.instance.ensureStarted();
    _attachListener();
  }

  void _syncAckReadThrough() {
    if (_bidProjectId.isEmpty || _vendorId.isEmpty) return;
    if (_messages.isEmpty) return;
    HomeownerMessagingCenter.instance.acknowledgeFabricatorThreadReadThrough(
      _bidProjectId,
      _vendorId,
      _messages.last.id,
    );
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
        _syncAckReadThrough();
        return;
      }
      final myUid = FirebaseAuth.instance.currentUser?.uid;
      for (final c in snap.docChanges) {
        if (c.type != DocumentChangeType.added) continue;
        final payload = c.doc.data();
        final sender = payload?['senderId']?.toString();
        if (sender == _vendorId &&
            myUid != null &&
            myUid.isNotEmpty &&
            myUid != _vendorId) {
          unawaited(BidChatIncomingFeedback.play());
        }
      }
      setState(() => _messages = snap.docs);
      _scrollToBottom();
      _syncAckReadThrough();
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
    } catch (e, stackTrace) {
      await reportAppError(
        screenName: 'HomeOwnerBidVendorChatPage',
        operation: 'sendVendorChatMessage',
        errorCategory: 'VendorChatSendError',
        message: 'Bid vendor chat message send failed',
        error: e,
        stackTrace: stackTrace,
        severity: ErrorSeverity.high,
        context: {
          'hasBidProjectId': _bidProjectId.isNotEmpty,
          'hasVendorId': _vendorId.isNotEmpty,
          'messageLength': text.length,
        },
      );
      if (mounted) {
        await AppMessagePopup.show(
          context,
          message: 'Could not send: $e',
          isError: true,
        );
      }
    }
  }

  Future<void> _pickAndSendPhoto() async {
    if (_busyImage) return;
    if (_bidProjectId.isEmpty || _vendorId.isEmpty) return;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || uid.isEmpty) return;

    final x = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 100,
    );
    if (x == null || !mounted) return;

    setState(() => _busyImage = true);
    try {
      final path = x.path;
      if (path.isEmpty) {
        if (mounted) {
          await AppMessagePopup.show(
            context,
            message: 'Could not read that image.',
            isError: true,
          );
        }
        return;
      }
      final b64 = await compressImageFileToBase64Jpeg(path);
      if (!mounted) return;
      if (b64 == null) {
        await AppMessagePopup.show(
          context,
          message:
              'Image is still too large after compression. Try a smaller photo.',
          isError: true,
        );
        return;
      }
      await FirebaseFirestore.instance
          .collection('bid_projects')
          .doc(_bidProjectId)
          .collection('vendor_chats')
          .doc(_vendorId)
          .collection('messages')
          .add({
            'senderId': uid,
            'text': kBidChatImagePlaceholderText,
            'messageType': kBidChatMessageTypeImage,
            'imageMime': 'image/jpeg',
            'imageBase64': b64,
            'createdAt': FieldValue.serverTimestamp(),
          });
    } catch (e, stackTrace) {
      await reportAppError(
        screenName: 'HomeOwnerBidVendorChatPage',
        operation: 'sendVendorChatPhoto',
        errorCategory: 'VendorChatPhotoSendError',
        message: 'Bid vendor chat photo send failed',
        error: e,
        stackTrace: stackTrace,
        severity: ErrorSeverity.high,
        context: {
          'hasBidProjectId': _bidProjectId.isNotEmpty,
          'hasVendorId': _vendorId.isNotEmpty,
        },
      );
      if (mounted) {
        await AppMessagePopup.show(
          context,
          message: 'Could not send photo: $e',
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _busyImage = false);
    }
  }

  String _timeLabel(dynamic createdAt) {
    if (createdAt is! Timestamp) return '';
    return DateFormat.jm().format(createdAt.toDate());
  }

  QueryDocumentSnapshot<Map<String, dynamic>>? _latestResponseDoc(
    List<QueryDocumentSnapshot<Map<String, dynamic>>>? docs,
  ) {
    if (docs == null || docs.isEmpty) return null;
    QueryDocumentSnapshot<Map<String, dynamic>>? best;
    Timestamp? bestTs;
    for (final d in docs) {
      final ca = d.data()['createdAt'];
      if (ca is! Timestamp) {
        best ??= d;
        continue;
      }
      if (bestTs == null || ca.toDate().isAfter(bestTs.toDate())) {
        bestTs = ca;
        best = d;
      }
    }
    return best ?? docs.first;
  }

  String _formatPkr(int v) => 'PKR ${_pkrFmt.format(v)}';

  String _projectTitleLine(Map<String, dynamic> project) {
    var t = (project['projectTitle'] ?? '').toString().trim();
    if (t.isEmpty) {
      final scope = (project['scope'] ?? '').toString().trim();
      t = scope.isNotEmpty ? scope : 'Marketplace project';
    }
    return t;
  }

  String _projectSpecsLine(Map<String, dynamic> project) {
    final scope = (project['scope'] ?? '').toString().trim();
    final payload = Map<String, dynamic>.from(
      (project['estimatePayload'] as Map?)?.cast<String, dynamic>() ?? const {},
    );
    final parts = <String>[];
    if (scope.isNotEmpty && scope != 'windows') parts.add(scope);
    if (scope == 'windows') {
      final n = payload['panelCount'] ?? payload['windowCount'];
      if (n is num) parts.add('${n.round()} windows');
    }
    final w = payload['width'] ?? payload['length'];
    final h = payload['height'];
    if (w != null && h != null) parts.add('$w × $h');
    final mat = (payload['material'] ?? payload['materialLabel'])
        ?.toString()
        .trim();
    if (mat != null && mat.isNotEmpty) parts.add(mat);
    return parts.join(' · ');
  }

  Widget _buildProposalSummaryCard(
    ResponsivePageData data, {
    required Map<String, dynamic> project,
    required Map<String, dynamic> response,
    required VoidCallback onCollapse,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final quote = (response['quotationAmount'] as num?)?.round() ?? 0;
    final proposal = (response['proposalText'] ?? '').toString().trim();
    final title = _projectTitleLine(project);
    final specs = _projectSpecsLine(project);
    final budget = bidProjectEstimatedAmountPkr(project);

    return Material(
      color: Colors.transparent,
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.all(data.sr(14)),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurface : Colors.white,
          borderRadius: BorderRadius.circular(data.sr(14)),
          border: Border.all(
            color: isDark ? AppColors.darkBorder : const Color(0xFFE5E7EB),
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x14000000),
              blurRadius: 10,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: EdgeInsets.all(data.sr(8)),
                  decoration: BoxDecoration(
                    gradient: AppColors.primaryGrGradient,
                    borderRadius: BorderRadius.circular(data.sr(10)),
                  ),
                  child: Icon(
                    Icons.request_quote_rounded,
                    color: Colors.white,
                    size: data.sr(22),
                  ),
                ),
                SizedBox(width: data.sx(10)),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Fabricator proposal',
                        style: TextStyle(
                          color: isDark
                              ? AppColors.darkMutedText
                              : const Color(0xFF6A7282),
                          fontSize: data.sp(12).clamp(11.0, 12.0),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      SizedBox(height: data.sy(4)),
                      Text(
                        quote > 0 ? _formatPkr(quote) : 'Quote amount not set',
                        style: TextStyle(
                          color: isDark
                              ? AppColors.darkText
                              : const Color(0xFF0A0A0A),
                          fontSize: data.sp(20).clamp(17.0, 20.0),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: onCollapse,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 32,
                    minHeight: 32,
                  ),
                  icon: Icon(
                    Icons.expand_less_rounded,
                    color: isDark
                        ? AppColors.darkMutedText
                        : const Color(0xFF9CA3AF),
                    size: data.sr(22),
                  ),
                  tooltip: 'Hide summary',
                ),
              ],
            ),
            SizedBox(height: data.sy(12)),
            Text(
              'Project',
              style: TextStyle(
                color: isDark
                    ? AppColors.darkMutedText
                    : const Color(0xFF6A7282),
                fontSize: data.sp(11).clamp(10.0, 11.0),
                fontWeight: FontWeight.w500,
              ),
            ),
            SizedBox(height: data.sy(2)),
            Text(
              title,
              style: TextStyle(
                color: isDark ? AppColors.darkText : const Color(0xFF374151),
                fontSize: data.sp(14).clamp(13.0, 14.0),
                fontWeight: FontWeight.w600,
              ),
            ),
            if (specs.isNotEmpty) ...[
              SizedBox(height: data.sy(6)),
              Text(
                specs,
                style: TextStyle(
                  color: isDark
                      ? AppColors.darkMutedText
                      : const Color(0xFF6B7280),
                  fontSize: data.sp(12).clamp(11.0, 12.0),
                  height: 1.35,
                ),
              ),
            ],
            if (budget > 0) ...[
              SizedBox(height: data.sy(8)),
              Text(
                'Your listed budget: ${_formatPkr(budget)}',
                style: TextStyle(
                  color: isDark
                      ? AppColors.darkMutedText
                      : const Color(0xFF6A7282),
                  fontSize: data.sp(12).clamp(11.0, 12.0),
                ),
              ),
            ],
            if (proposal.isNotEmpty) ...[
              SizedBox(height: data.sy(12)),
              Text(
                'Proposal',
                style: TextStyle(
                  color: isDark
                      ? AppColors.darkMutedText
                      : const Color(0xFF6A7282),
                  fontSize: data.sp(11).clamp(10.0, 11.0),
                  fontWeight: FontWeight.w500,
                ),
              ),
              SizedBox(height: data.sy(4)),
              Text(
                proposal,
                maxLines: 6,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: isDark ? AppColors.darkText : const Color(0xFF4B5563),
                  fontSize: data.sp(12).clamp(11.0, 12.0),
                  height: 1.45,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';

    return ResponsivePage(
      designWidth: _designWidth,
      designHeight: _designHeight,
      backgroundColor: Theme.of(context).brightness == Brightness.dark
          ? AppColors.darkBackground
          : const Color(0xFFF0F5F3),
      statusBarForegroundColor: Theme.of(context).brightness == Brightness.dark
          ? Colors.white
          : Colors.black,
      resizeToAvoidBottomInset: true,
      builder: (context, data) {
        if (_bidProjectId.isEmpty || _vendorId.isEmpty) {
          return Column(
            children: [
              _buildHeader(context, data, 'Chat'),
              Expanded(
                child: Center(
                  child: Padding(
                    padding: EdgeInsets.all(data.sx(24)),
                    child: Text(
                      'This conversation is not available.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: const Color(0xFF8C95A3),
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
            _buildHeader(context, data, _peerTitle),
            Expanded(
              child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                stream: FirebaseFirestore.instance
                    .collection('bid_projects')
                    .doc(_bidProjectId)
                    .snapshots(),
                builder: (context, projectSnap) {
                  return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    stream: FirebaseFirestore.instance
                        .collection('bid_projects')
                        .doc(_bidProjectId)
                        .collection('responses')
                        .where('vendorId', isEqualTo: _vendorId)
                        .snapshots(),
                    builder: (context, responseSnap) {
                      final project = projectSnap.data?.data();
                      final responseDoc = _latestResponseDoc(
                        responseSnap.data?.docs,
                      );
                      final response = responseDoc?.data();

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (project != null &&
                              response != null &&
                              !_proposalCardCollapsed)
                            Padding(
                              padding: EdgeInsets.fromLTRB(
                                data.sx(20),
                                data.sy(12),
                                data.sx(20),
                                0,
                              ),
                              child: _buildProposalSummaryCard(
                                data,
                                project: project,
                                response: response,
                                onCollapse: () => setState(
                                  () => _proposalCardCollapsed = true,
                                ),
                              ),
                            ),
                          if (project != null &&
                              response != null &&
                              _proposalCardCollapsed)
                            Align(
                              alignment: Alignment.centerLeft,
                              child: Padding(
                                padding: EdgeInsets.fromLTRB(
                                  data.sx(12),
                                  data.sy(6),
                                  data.sx(12),
                                  0,
                                ),
                                child: TextButton.icon(
                                  onPressed: () => setState(
                                    () => _proposalCardCollapsed = false,
                                  ),
                                  icon: Icon(
                                    Icons.receipt_long_rounded,
                                    size: data.sr(18),
                                    color: AppColors.primaryGrStart,
                                  ),
                                  label: Text(
                                    'Show proposal summary',
                                    style: TextStyle(
                                      color: AppColors.primaryGrStart,
                                      fontSize: data.sp(13).clamp(12.0, 13.0),
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          Expanded(
                            child: _messages.isEmpty
                                ? Center(
                                    child: Padding(
                                      padding: EdgeInsets.all(data.sx(24)),
                                      child: Text(
                                        response == null
                                            ? 'No proposal from this fabricator yet.\nYou can still send a message.'
                                            : 'No messages yet.\nSay hello or ask a question about the proposal.',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          color: const Color(0xFF8C95A3),
                                          fontSize: data
                                              .sp(14)
                                              .clamp(12.0, 14.0),
                                          height: 1.45,
                                        ),
                                      ),
                                    ),
                                  )
                                : ListView.builder(
                                    controller: _scroll,
                                    padding: EdgeInsets.fromLTRB(
                                      data.sx(20),
                                      data.sy(12),
                                      data.sx(20),
                                      data.sy(10),
                                    ),
                                    itemCount: _messages.length,
                                    itemBuilder: (context, i) {
                                      final doc = _messages[i];
                                      final m = doc.data();
                                      final senderId = (m['senderId'] ?? '')
                                          .toString();
                                      final rawText = (m['text'] ?? '')
                                          .toString();
                                      final b64 = (m['imageBase64'] ?? '')
                                          .toString();
                                      final isImage =
                                          (m['messageType'] ?? '').toString() ==
                                              kBidChatMessageTypeImage &&
                                          b64.isNotEmpty;
                                      Uint8List? imageBytes;
                                      if (isImage) {
                                        try {
                                          imageBytes = base64Decode(b64);
                                        } catch (_) {}
                                      }
                                      final hideCaption =
                                          isImage &&
                                          rawText.trim() ==
                                              kBidChatImagePlaceholderText;
                                      final textForBubble = hideCaption
                                          ? ''
                                          : rawText;
                                      final isMe = senderId == uid;
                                      final showName = !isMe;
                                      return Padding(
                                        padding: EdgeInsets.only(
                                          bottom: data.sy(20),
                                        ),
                                        child: isMe
                                            ? _rightBubble(
                                                data,
                                                text:
                                                    textForBubble.trim().isEmpty
                                                    ? null
                                                    : textForBubble,
                                                imageBytes: imageBytes,
                                                time: _timeLabel(
                                                  m['createdAt'],
                                                ),
                                              )
                                            : _leftBubble(
                                                data,
                                                message: textForBubble,
                                                imageBytes: imageBytes,
                                                showAvatar: true,
                                                showName: showName,
                                                time: _timeLabel(
                                                  m['createdAt'],
                                                ),
                                              ),
                                      );
                                    },
                                  ),
                          ),
                        ],
                      );
                    },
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
  ) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        data.sx(20),
        data.sy(59) + 3,
        data.sx(20),
        data.sy(10),
      ),
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark
            ? AppColors.darkSurface
            : Colors.white,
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
            onTap: () => Navigator.of(context).maybePop(),
            borderRadius: BorderRadius.circular(data.sr(12)),
            child: SizedBox(
              width: data.sr(20),
              height: data.sr(20),
              child: Icon(
                Icons.arrow_back_rounded,
                size: data.sr(20),
                color: Theme.of(context).brightness == Brightness.dark
                    ? AppColors.darkText
                    : const Color(0xFF323232),
              ),
            ),
          ),
          SizedBox(width: data.sx(12)),
          Container(
            width: data.sr(44),
            height: data.sr(44),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: Theme.of(context).brightness == Brightness.dark
                    ? AppColors.darkBorder
                    : const Color(0xFF4A5565),
              ),
            ),
            child: Icon(
              Icons.handyman_outlined,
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
                color: Theme.of(context).brightness == Brightness.dark
                    ? AppColors.darkText
                    : const Color(0xFF4A5565),
                fontSize: data.sp(16).clamp(15.0, 16.0),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _leftBubble(
    ResponsivePageData data, {
    required String message,
    Uint8List? imageBytes,
    required bool showAvatar,
    required bool showName,
    required String time,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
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
              Icons.handyman_outlined,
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
                    color: isDark
                        ? AppColors.darkText
                        : const Color(0xFF646464),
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
                  color: isDark ? AppColors.darkSurfaceElevated : Colors.white,
                  borderRadius: BorderRadius.only(
                    topRight: Radius.circular(data.sr(20)),
                    bottomLeft: Radius.circular(data.sr(20)),
                    bottomRight: Radius.circular(data.sr(20)),
                  ),
                ),
                child: _bubbleBody(
                  context,
                  data,
                  message: message,
                  imageBytes: imageBytes,
                  textStyle: TextStyle(
                    color: isDark
                        ? AppColors.darkText
                        : const Color(0xFF646464),
                    fontSize: data.sp(12).clamp(11.0, 12.0),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              SizedBox(height: data.sy(8)),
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textStyle = TextStyle(
      color: isDark ? AppColors.darkText : const Color(0xFF646464),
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
              color: isDark ? AppColors.darkSurfaceElevated : Colors.white,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(data.sr(20)),
                bottomLeft: Radius.circular(data.sr(20)),
                bottomRight: Radius.circular(data.sr(20)),
              ),
            ),
            child: _bubbleBody(
              context,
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
              color: isDark ? AppColors.darkMutedText : const Color(0xFF797C7B),
              fontSize: data.sp(10).clamp(9.0, 10.0),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _bubbleBody(
    BuildContext context,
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
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final memCacheSide = (maxW * 2 * dpr).round().clamp(1, 4096);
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
              cacheWidth: memCacheSide,
              cacheHeight: memCacheSide,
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
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark
            ? AppColors.darkSurface
            : Colors.white,
        boxShadow: [
          BoxShadow(
            color: Color(0x1A224630),
            blurRadius: 7.7,
            offset: Offset(0, -3),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_busyImage)
            Padding(
              padding: EdgeInsets.only(bottom: data.sy(8)),
              child: const LinearProgressIndicator(
                minHeight: 2,
                color: AppColors.primaryGrStart,
              ),
            ),
          Row(
            children: [
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: _busyImage ? null : _pickAndSendPhoto,
                  borderRadius: BorderRadius.circular(data.sr(12)),
                  child: Padding(
                    padding: EdgeInsets.all(data.sr(8)),
                    child: Icon(
                      Icons.image_outlined,
                      size: data.sr(24),
                      color: _busyImage
                          ? const Color(0xFF797C7B)
                          : AppColors.primaryGrStart,
                    ),
                  ),
                ),
              ),
              SizedBox(width: data.sx(4)),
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
        ],
      ),
    );
  }
}
