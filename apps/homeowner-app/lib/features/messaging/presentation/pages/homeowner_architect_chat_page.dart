import 'package:app/features/messaging/presentation/widgets/professional_chat_composer.dart';
import 'package:app/features/messaging/data/support/chat_photo_picker.dart';
import 'package:app/features/messaging/presentation/widgets/chat_photo.dart';
import 'package:app/features/messaging/presentation/widgets/chat_product.dart';
import 'package:app/core/navigation/route_args.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/messaging/presentation/widgets/conversation_error_state.dart';
import 'package:app/features/messaging/data/support/conversation_error_message.dart';
import 'package:app/shared/widgets/firestore_image.dart';
import 'package:get_estimates_chat/get_estimates_chat.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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
  bool _readMarked = false;
  ConversationCubit? _chat;
  String _inquiryId = '';
  String? _lastMessageId;
  DateTime? _lastVisibleMessageAt;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(() => _markRead(_inquiryId));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final id =
        (RouteArgs.string(RouteArgs.fromContext(context), 'inquiryId') ?? '')
            .trim();
    if (id.isEmpty || id == _inquiryId) return;
    _inquiryId = id;
    _chat?.close();
    _chat = ConversationCubit(
      ConversationActions(
        FirestoreDesignerConversation(inquiryId: id, senderRole: 'homeowner'),
      ),
    );
  }

  @override
  void dispose() {
    _chat?.close();
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _send(String inquiryId, {bool photo = false}) async {
    final text = photo ? 'Photo' : _controller.text.trim();
    if (text.isEmpty || _chat == null || _sending) return;
    setState(() => _sending = true);
    try {
      final image = photo ? await pickChatPhoto() : null;
      if (photo && image == null) return;
      if (!mounted) return;
      await _chat!.send(text: text, imageBase64: image);
      if (!mounted) return;
      if (!photo && _controller.text.trim() == text) _controller.clear();
      _jumpToBottom();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(conversationErrorMessage(error))),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _markRead(String inquiryId) async {
    final seenAt = _lastVisibleMessageAt;
    if (_readMarked ||
        inquiryId.isEmpty ||
        seenAt == null ||
        !mounted ||
        ModalRoute.of(context)?.isCurrent != true ||
        WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed ||
        !_scrollController.hasClients ||
        _scrollController.position.extentAfter > 1) {
      return;
    }
    _readMarked = true;
    try {
      _readMarked = await _chat!.markRead(seenAt);
    } catch (_) {
      _readMarked = false;
    }
  }

  void _jumpToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _scrollController.hasClients) {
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final args = RouteArgs.fromContext(context);
    final inquiryId = (RouteArgs.string(args, 'inquiryId') ?? '').trim();
    final homeownerName =
        RouteArgs.string(args, 'homeownerName')?.trim().isNotEmpty == true
        ? RouteArgs.string(args, 'homeownerName')!.trim()
        : 'Designer';
    final brief = RouteArgs.string(args, 'brief') ?? '';
    final createdAt = RouteArgs.string(args, 'createdAt');
    final architectAvatarUrl =
        RouteArgs.string(args, 'architectAvatarUrl') ?? '';
    if (!_readMarked && inquiryId.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _markRead(inquiryId);
      });
    }

    // The app's edge-to-edge shell removes the iOS top inset. Restore the
    // window inset for this page's standard AppBar.
    final mediaQuery = MediaQuery.of(context);
    final view = View.of(context);
    final topInset = view.padding.top / view.devicePixelRatio;
    return MediaQuery(
      data: mediaQuery.copyWith(
        padding: mediaQuery.padding.copyWith(top: topInset),
        viewPadding: mediaQuery.viewPadding.copyWith(
          top: view.viewPadding.top / view.devicePixelRatio,
        ),
      ),
      child: Scaffold(
        backgroundColor: isDark
            ? AppColors.darkBackground
            : const Color(0xFFF0F5F3),
        appBar: AppBar(
          toolbarHeight: 64,
          leading: IconButton(
            tooltip: 'Back',
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Icon(Icons.arrow_back_rounded, size: 20),
          ),
          backgroundColor: isDark ? AppColors.darkSurface : Colors.white,
          foregroundColor: isDark
              ? AppColors.darkText
              : const Color(0xFF25352E),
          surfaceTintColor: Colors.transparent,
          systemOverlayStyle: isDark
              ? SystemUiOverlayStyle.light
              : SystemUiOverlayStyle.dark,
          elevation: 2,
          shadowColor: const Color(0x1F000000),
          titleSpacing: 0,
          title: Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: isDark
                    ? AppColors.darkSurfaceElevated
                    : const Color(0xFFEAF4EF),
                child: ClipOval(
                  child: architectAvatarUrl.trim().isNotEmpty
                      ? FirestoreImage(
                          uri: architectAvatarUrl,
                          width: 44,
                          height: 44,
                          fit: BoxFit.cover,
                          placeholder: const Icon(
                            Icons.architecture_rounded,
                            color: Color(0xFF3F8062),
                          ),
                        )
                      : const Icon(
                          Icons.architecture_rounded,
                          color: Color(0xFF3F8062),
                        ),
                ),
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
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      '●  Professional contact',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10,
                        color: isDark
                            ? AppColors.darkMutedText
                            : const Color(0xFF7A8982),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        body: Column(
          children: [
            Expanded(
              child: inquiryId.isEmpty
                  ? const Center(
                      child: Text('This conversation is unavailable.'),
                    )
                  : StreamBuilder<ConversationState>(
                      stream: _chat!.stream,
                      initialData: _chat!.state,
                      builder: (context, snapshot) {
                        final state =
                            snapshot.data ?? ConversationState(loading: true);
                        final docs = state.messages;
                        final peerReadAt = state.peerReadAt;
                        final showBrief = brief.trim().isNotEmpty;
                        if (snapshot.hasError ||
                            (state.error != null && docs.isEmpty)) {
                          return ConversationErrorState(
                            error: snapshot.error ?? state.error,
                            onRetry: () => setState(() {
                              _chat?.close();
                              _chat = ConversationCubit(
                                ConversationActions(
                                  FirestoreDesignerConversation(
                                    inquiryId: inquiryId,
                                    senderRole: 'homeowner',
                                  ),
                                ),
                              );
                            }),
                          );
                        }
                        if (state.loading) {
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        }
                        if (docs.isEmpty && !showBrief) {
                          return ListView(
                            padding: const EdgeInsets.fromLTRB(20, 28, 20, 20),
                            children: [
                              Container(
                                padding: const EdgeInsets.all(20),
                                decoration: BoxDecoration(
                                  color:
                                      Theme.of(context).brightness ==
                                          Brightness.dark
                                      ? AppColors.darkSurface
                                      : Colors.white,
                                  borderRadius: BorderRadius.circular(24),
                                  border: Border.all(
                                    color: isDark
                                        ? AppColors.darkBorder
                                        : const Color(0xFFE1ECE6),
                                  ),
                                ),
                                child: Column(
                                  children: [
                                    CircleAvatar(
                                      radius: 32,
                                      backgroundColor: isDark
                                          ? AppColors.darkSurfaceElevated
                                          : const Color(0xFFEAF4EF),
                                      child: ClipOval(
                                        child: architectAvatarUrl.isEmpty
                                            ? const Icon(
                                                Icons.architecture_rounded,
                                                color: Color(0xFF4F9672),
                                              )
                                            : FirestoreImage(
                                                uri: architectAvatarUrl,
                                                width: 64,
                                                height: 64,
                                                fit: BoxFit.cover,
                                              ),
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      homeownerName,
                                      style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    const Text('Your project contact'),
                                    const SizedBox(height: 16),
                                    const Text(
                                      'Send a message to start the conversation.',
                                      textAlign: TextAlign.center,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          );
                        }
                        final lastId = docs.isEmpty ? null : docs.last.id;
                        final lastAt = docs.isEmpty
                            ? null
                            : docs.last.createdAt;
                        final receiptChanged = lastAt != _lastVisibleMessageAt;
                        _lastVisibleMessageAt =
                            docs.isNotEmpty && !docs.last.pending
                            ? lastAt
                            : null;
                        if (lastId != _lastMessageId || receiptChanged) {
                          final nearBottom =
                              !_scrollController.hasClients ||
                              _scrollController.position.extentAfter < 120;
                          _lastMessageId = lastId;
                          _readMarked = false;
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            if (!mounted) return;
                            if (nearBottom) _jumpToBottom();
                            if (nearBottom) _markRead(inquiryId);
                          });
                        }
                        return ListView.builder(
                          controller: _scrollController,
                          padding: const EdgeInsets.fromLTRB(14, 18, 14, 16),
                          itemCount:
                              docs.length +
                              (showBrief ? 1 : 0) +
                              (state.hasEarlier ? 1 : 0),
                          itemBuilder: (context, rowIndex) {
                            final hasEarlier = state.hasEarlier;
                            if (hasEarlier && rowIndex == 0) {
                              return TextButton(
                                onPressed: state.loadingEarlier
                                    ? null
                                    : () => _chat!.loadEarlier(),
                                child: const Text('Load earlier messages'),
                              );
                            }
                            final index = rowIndex - (hasEarlier ? 1 : 0);
                            final data = showBrief && index == 0
                                ? ConversationMessage(
                                    id: 'brief',
                                    senderId: _chat!.ownerId,
                                    text: brief,
                                    createdAt: DateTime.tryParse(
                                      createdAt ?? '',
                                    ),
                                  )
                                : docs[index - (showBrief ? 1 : 0)];
                            final mine = data.senderId == _chat!.ownerId;
                            return _WhatsAppBubble(
                              product: data.product,
                              imageBase64: data.imageBase64,
                              text: data.text,
                              mine: mine,
                              time: _time(context, data.createdAt),
                              read:
                                  data.createdAt != null &&
                                  !data.pending &&
                                  peerReadAt != null &&
                                  !data.createdAt!.isAfter(peerReadAt),
                            );
                          },
                        );
                      },
                    ),
            ),
            ProfessionalChatComposer(
              controller: _controller,
              bottomInset: MediaQuery.paddingOf(context).bottom,
              sending: _sending,
              onSend: inquiryId.isEmpty ? null : () => _send(inquiryId),
              onPhoto: inquiryId.isEmpty
                  ? null
                  : () => _send(inquiryId, photo: true),
            ),
          ],
        ),
      ),
    );
  }

  String _time(BuildContext context, Object? value) {
    DateTime? date;
    if (value is DateTime) date = value;
    if (date == null && value is String) date = DateTime.tryParse(value);
    if (date == null) return 'now';
    return MaterialLocalizations.of(
      context,
    ).formatTimeOfDay(TimeOfDay.fromDateTime(date));
  }
}

class _WhatsAppBubble extends StatelessWidget {
  const _WhatsAppBubble({
    this.imageBase64 = '',
    this.product,
    required this.read,
    required this.text,
    required this.mine,
    required this.time,
  });

  final String text;
  final String imageBase64;
  final Map<String, dynamic>? product;
  final bool mine;
  final bool read;
  final String time;

  @override
  Widget build(BuildContext context) => Align(
    alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
    child: Container(
      constraints: const BoxConstraints(maxWidth: 320),
      margin: const EdgeInsets.only(bottom: 7),
      padding: const EdgeInsets.fromLTRB(12, 8, 8, 7),
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark
            ? AppColors.darkSurfaceElevated
            : Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(mine ? 20 : 0),
          topRight: Radius.circular(mine ? 0 : 20),
          bottomLeft: const Radius.circular(20),
          bottomRight: const Radius.circular(20),
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 2,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Flexible(
            child: product != null
                ? ChatProduct(product: product!)
                : imageBase64.isNotEmpty
                ? ChatPhoto(encoded: imageBase64)
                : Text(
                    text,
                    style: TextStyle(
                      color: Theme.of(context).brightness == Brightness.dark
                          ? AppColors.darkText
                          : const Color(0xFF202C33),
                      fontSize: 15,
                      height: 1.28,
                    ),
                  ),
          ),
          const SizedBox(width: 7),
          Text(
            time,
            style: TextStyle(
              color: Theme.of(context).brightness == Brightness.dark
                  ? AppColors.darkMutedText
                  : const Color(0xFF667781),
              fontSize: 10,
            ),
          ),
          if (mine) ...[
            const SizedBox(width: 2),
            Icon(
              Icons.done_all_rounded,
              size: 15,
              color: read
                  ? const Color(0xFF53BDEB)
                  : Theme.of(context).brightness == Brightness.dark
                  ? AppColors.darkMutedText
                  : const Color(0xFF667781),
            ),
          ],
        ],
      ),
    ),
  );
}
