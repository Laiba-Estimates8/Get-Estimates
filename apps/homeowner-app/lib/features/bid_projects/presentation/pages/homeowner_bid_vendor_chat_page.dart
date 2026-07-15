import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:app/app/router/app_router.dart';
import 'package:app/features/messaging/data/support/bid_chat_image_encode.dart';
import 'package:app/features/messaging/data/support/bid_chat_incoming_feedback.dart';
import 'package:app/features/messaging/data/repositories/homeowner_messaging_center.dart';
import 'package:app/core/navigation/route_args.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/auth/application/use_cases/homeowner_auth_session_use_case.dart';
import 'package:app/features/bid_projects/data/repositories/firestore_bid_projects_repository.dart';
import 'package:app/features/bid_projects/domain/entities/bid_project_models.dart';
import 'package:app/features/bid_projects/presentation/widgets/home_owner_marketplace_estimate_price_card.dart'
    show bidProjectEstimatedAmountPkr;
import 'package:app/shared/widgets/firestore_image.dart';
import 'package:app/shared/widgets/app_message_popup.dart';
import 'package:app/shared/presentation/responsive_page.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

String _normalizeBidProjectLabel(String value) {
  final cleaned = value
      .trim()
      .replaceAll(RegExp(r'[_-]+'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ');
  if (cleaned.isEmpty) return value.trim();
  return cleaned
      .split(' ')
      .map((word) {
        if (word.isEmpty) return word;
        return '${word[0].toUpperCase()}${word.substring(1).toLowerCase()}';
      })
      .join(' ');
}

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

  StreamSubscription<List<HomeownerBidChatMessage>>? _sub;
  Stream<HomeownerBidChatContext?>? _chatContextStream;
  List<HomeownerBidChatMessage> _messages = [];

  bool _routeParsed = false;
  bool _primed = false;
  String _bidProjectId = '';
  String _vendorId = '';
  String _peerTitle = 'Chat';

  /// Collapse the proposal summary card (chevron); stays off until expanded again.
  bool _proposalCardCollapsed = false;

  bool _busyImage = false;
  String _companyName = '';
  String _avatarUrl = '';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_routeParsed) return;
    _routeParsed = true;
    final a = RouteArgs.fromContext(context);
    _bidProjectId = RouteArgs.string(a, 'bidProjectId') ?? '';
    _vendorId = RouteArgs.string(a, 'vendorId') ?? '';
    _peerTitle = RouteArgs.string(a, 'peerTitle') ?? 'Chat';
    _companyName = RouteArgs.string(a, 'companyName') ?? '';
    _avatarUrl = RouteArgs.string(a, 'avatarUrl') ?? '';
    HomeownerMessagingCenter.instance.ensureStarted();
    if (_bidProjectId.isNotEmpty && _vendorId.isNotEmpty) {
      _chatContextStream = FirestoreHomeownerBidProjectsRepository.instance
          .watchBidChatContext(
            bidProjectId: _bidProjectId,
            vendorId: _vendorId,
          );
    }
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
    _sub = FirestoreHomeownerBidProjectsRepository.instance
        .watchBidChatMessages(bidProjectId: _bidProjectId, vendorId: _vendorId)
        .listen((messages) {
          if (!_primed) {
            _primed = true;
            setState(() => _messages = messages);
            _scrollToBottom();
            _syncAckReadThrough();
            return;
          }
          final myUid =
              HomeownerAuthSessionUseCase.instance.authenticatedUser?.uid;
          for (final message in messages.skip(_messages.length)) {
            final sender = message.senderId;
            if (sender == _vendorId &&
                myUid != null &&
                myUid.isNotEmpty &&
                myUid != _vendorId) {
              unawaited(BidChatIncomingFeedback.play());
            }
          }
          setState(() => _messages = messages);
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
    final uid = HomeownerAuthSessionUseCase.instance.authenticatedUser?.uid;
    if (text.isEmpty || uid == null || uid.isEmpty) return;
    if (_bidProjectId.isEmpty || _vendorId.isEmpty) return;
    _controller.clear();
    setState(() {});
    try {
      await FirestoreHomeownerBidProjectsRepository.instance.sendBidChatMessage(
        bidProjectId: _bidProjectId,
        vendorId: _vendorId,
        text: text,
      );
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

  Future<void> _pickAndSendPhoto() async {
    if (_busyImage) return;
    if (_bidProjectId.isEmpty || _vendorId.isEmpty) return;
    final uid = HomeownerAuthSessionUseCase.instance.authenticatedUser?.uid;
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
      await FirestoreHomeownerBidProjectsRepository.instance.sendBidChatMessage(
        bidProjectId: _bidProjectId,
        vendorId: _vendorId,
        text: kBidChatImagePlaceholderText,
        messageType: kBidChatMessageTypeImage,
        imageMime: 'image/jpeg',
        imageBase64: b64,
      );
    } catch (e) {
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

  String _timeLabel(DateTime? createdAt) {
    if (createdAt == null) return '';
    return DateFormat.jm().format(createdAt);
  }

  String _formatPkr(int v) => 'PKR ${_pkrFmt.format(v)}';

  String _resolveAvatarUrl(Map<String, dynamic>? response) {
    final map = response ?? const <String, dynamic>{};
    final direct =
        (resolveFirestoreImageUri(map) ??
                map['photoUrl'] ??
                map['photoURL'] ??
                map['profileImageUrl'] ??
                map['profileImage'] ??
                map['avatarUrl'] ??
                map['imageUrl'] ??
                '')
            .toString()
            .trim();
    if (direct.isNotEmpty) return direct;
    return _avatarUrl.trim();
  }

  String _resolveCompanyName(Map<String, dynamic>? response) {
    final map = response ?? const <String, dynamic>{};
    final direct = (map['companyName'] ?? map['vendorCompany'] ?? '')
        .toString()
        .trim();
    if (direct.isNotEmpty) return direct;
    return _companyName.trim();
  }

  void _openFabricatorProfile({Map<String, dynamic>? response}) {
    AppRouter.push(
      context,
      AppRouter.homeOwnerFabricatorProfile,
      arguments: {
        'vendorId': _vendorId,
        'vendorName': _peerTitle,
        'companyName': _resolveCompanyName(response),
        'avatarUrl': _resolveAvatarUrl(response),
        'bidProjectId': _bidProjectId,
      },
    );
  }

  String _projectTitleLine(Map<String, dynamic> project) {
    var t = (project['projectTitle'] ?? '').toString().trim();
    if (t.isEmpty) {
      final scope = (project['scope'] ?? '').toString().trim();
      t = scope.isNotEmpty
          ? _normalizeBidProjectLabel(scope)
          : 'Marketplace project';
    }
    return t;
  }

  String _projectSpecsLine(Map<String, dynamic> project) {
    final scope = (project['scope'] ?? '').toString().trim();
    final payload = Map<String, dynamic>.from(
      (project['estimatePayload'] as Map?)?.cast<String, dynamic>() ?? const {},
    );
    final parts = <String>[];
    if (scope.isNotEmpty && scope != 'windows') {
      parts.add(_normalizeBidProjectLabel(scope));
    }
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
    if (mat != null && mat.isNotEmpty) {
      parts.add(_normalizeBidProjectLabel(mat));
    }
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
    final uid =
        HomeownerAuthSessionUseCase.instance.authenticatedUser?.uid ?? '';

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
              _buildHeader(context, data, 'Chat', avatarUrl: _avatarUrl),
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
            Expanded(
              child: StreamBuilder<HomeownerBidChatContext?>(
                stream: _chatContextStream,
                builder: (context, contextSnap) {
                  final chatContext = contextSnap.data;
                  final project = chatContext?.projectData;
                  final response = chatContext?.responseData;

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildHeader(
                        context,
                        data,
                        _peerTitle,
                        avatarUrl: _resolveAvatarUrl(response),
                        onAvatarTap: () =>
                            _openFabricatorProfile(response: response),
                        onTitleTap: () =>
                            _openFabricatorProfile(response: response),
                      ),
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
                            onCollapse: () =>
                                setState(() => _proposalCardCollapsed = true),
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
                                      fontSize: data.sp(14).clamp(12.0, 14.0),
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
                                  final message = _messages[i];
                                  final senderId = message.senderId;
                                  final rawText = message.text;
                                  final b64 = message.imageBase64;
                                  final isImage =
                                      message.messageType ==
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
                                            text: textForBubble.trim().isEmpty
                                                ? null
                                                : textForBubble,
                                            imageBytes: imageBytes,
                                            time: _timeLabel(message.createdAt),
                                          )
                                        : _leftBubble(
                                            data,
                                            message: textForBubble,
                                            imageBytes: imageBytes,
                                            showAvatar: true,
                                            showName: showName,
                                            time: _timeLabel(message.createdAt),
                                            avatarUrl: _resolveAvatarUrl(
                                              response,
                                            ),
                                            onAvatarTap: () =>
                                                _openFabricatorProfile(
                                                  response: response,
                                                ),
                                          ),
                                  );
                                },
                              ),
                      ),
                    ],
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
    String title, {
    String avatarUrl = '',
    VoidCallback? onAvatarTap,
    VoidCallback? onTitleTap,
  }) {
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
          InkWell(
            onTap: onAvatarTap,
            borderRadius: BorderRadius.circular(data.sr(22)),
            child: Container(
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
              clipBehavior: Clip.antiAlias,
              child: avatarUrl.trim().isNotEmpty
                  ? FirestoreImage(
                      uri: avatarUrl.trim(),
                      fit: BoxFit.cover,
                      width: double.infinity,
                      height: double.infinity,
                      placeholder: Icon(
                        Icons.handyman_outlined,
                        color: AppColors.primaryGrStart,
                        size: data.sr(24),
                      ),
                    )
                  : Icon(
                      Icons.handyman_outlined,
                      color: AppColors.primaryGrStart,
                      size: data.sr(24),
                    ),
            ),
          ),
          SizedBox(width: data.sx(12)),
          Expanded(
            child: InkWell(
              onTap: onTitleTap,
              borderRadius: BorderRadius.circular(data.sr(6)),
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
    String avatarUrl = '',
    VoidCallback? onAvatarTap,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showAvatar)
          InkWell(
            onTap: onAvatarTap,
            borderRadius: BorderRadius.circular(data.sr(20)),
            child: Container(
              width: data.sr(40),
              height: data.sr(40),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.primaryGrStart),
              ),
              clipBehavior: Clip.antiAlias,
              child: avatarUrl.trim().isNotEmpty
                  ? FirestoreImage(
                      uri: avatarUrl.trim(),
                      fit: BoxFit.cover,
                      width: double.infinity,
                      height: double.infinity,
                      placeholder: Icon(
                        Icons.handyman_outlined,
                        size: data.sr(22),
                        color: AppColors.primaryGrStart,
                      ),
                    )
                  : Icon(
                      Icons.handyman_outlined,
                      size: data.sr(22),
                      color: AppColors.primaryGrStart,
                    ),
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
