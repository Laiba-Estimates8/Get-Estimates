import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:app/core/navigation/route_args.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/auth/application/use_cases/homeowner_auth_session_use_case.dart';
import 'package:app/features/messaging/data/repositories/homeowner_public_fabricator_contact_repository.dart';
import 'package:app/features/messaging/data/support/bid_chat_image_encode.dart';
import 'package:app/features/messaging/domain/entities/public_fabricator_contact_models.dart';
import 'package:app/shared/widgets/app_message_popup.dart';
import 'package:app/shared/widgets/firestore_image.dart';
import 'package:app/shared/presentation/responsive_page.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

class HomeownerPublicFabricatorChatPage extends StatefulWidget {
  const HomeownerPublicFabricatorChatPage({super.key});

  static const designWidth = 375.0;
  static const designHeight = 812.0;

  @override
  State<HomeownerPublicFabricatorChatPage> createState() =>
      _HomeownerPublicFabricatorChatPageState();
}

class _HomeownerPublicFabricatorChatPageState
    extends State<HomeownerPublicFabricatorChatPage> {
  final HomeownerPublicFabricatorContactRepository _repository =
      HomeownerPublicFabricatorContactRepository();
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  late final String _fabricatorId;
  late final String _fabricatorName;
  late final String _companyName;
  late final String _avatarUrl;
  late final String _source;
  late final String _sourceProjectId;
  Stream<PublicFabricatorContactThreadView?>? _threadStream;
  bool _routeParsed = false;
  bool _sending = false;
  bool _sendingPhoto = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_routeParsed) {
      return;
    }
    _routeParsed = true;
    final args = RouteArgs.fromContext(context);
    _fabricatorId = RouteArgs.string(args, 'vendorId') ?? '';
    _fabricatorName = RouteArgs.string(args, 'vendorName') ?? 'Fabricator';
    _companyName = RouteArgs.string(args, 'companyName') ?? '';
    _avatarUrl = RouteArgs.string(args, 'avatarUrl') ?? '';
    _source = RouteArgs.string(args, 'source') ?? 'public_profile';
    _sourceProjectId = RouteArgs.string(args, 'sourceProjectId') ?? '';
    if (_fabricatorId.trim().isNotEmpty) {
      _threadStream = _repository.watchThread(
        fabricatorId: _fabricatorId,
        fabricatorName: _fabricatorName,
        companyName: _companyName,
        avatarUrl: _avatarUrl,
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) {
        return;
      }
      _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
    });
  }

  Future<void> _send() async {
    final homeownerId =
        HomeownerAuthSessionUseCase.instance.authenticatedUser?.uid ?? '';
    final text = _controller.text.trim();
    if (_sending || _sendingPhoto || homeownerId.isEmpty || text.isEmpty) {
      return;
    }
    setState(() => _sending = true);
    _controller.clear();
    try {
      await _repository.sendMessage(
        fabricatorId: _fabricatorId,
        fabricatorName: _fabricatorName,
        companyName: _companyName,
        avatarUrl: _avatarUrl,
        text: text,
        source: _source,
        sourceProjectId: _sourceProjectId,
      );
    } catch (error) {
      if (mounted) {
        await AppMessagePopup.show(
          context,
          title: 'Message not sent',
          message: '$error',
          isError: true,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _sending = false);
      }
    }
  }

  Future<void> _pickAndSendPhoto() async {
    final homeownerId =
        HomeownerAuthSessionUseCase.instance.authenticatedUser?.uid ?? '';
    if (_sending || _sendingPhoto || homeownerId.isEmpty) {
      return;
    }

    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 100,
    );
    if (picked == null || !mounted) {
      return;
    }

    setState(() => _sendingPhoto = true);
    try {
      final b64 = await compressImageFileToBase64Jpeg(picked.path);
      if (!mounted) {
        return;
      }
      if (b64 == null) {
        await AppMessagePopup.show(
          context,
          title: 'Photo not sent',
          message:
              'Image is still too large after compression. Try a smaller photo.',
          isError: true,
        );
        return;
      }
      await _repository.sendMessage(
        fabricatorId: _fabricatorId,
        fabricatorName: _fabricatorName,
        companyName: _companyName,
        avatarUrl: _avatarUrl,
        text: kBidChatImagePlaceholderText,
        source: _source,
        sourceProjectId: _sourceProjectId,
        messageType: kBidChatMessageTypeImage,
        imageBase64: b64,
      );
    } catch (error) {
      if (mounted) {
        await AppMessagePopup.show(
          context,
          title: 'Photo not sent',
          message: '$error',
          isError: true,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _sendingPhoto = false);
      }
    }
  }

  String _timeLabel(DateTime? value) {
    if (value == null) {
      return '';
    }
    return DateFormat.jm().format(value);
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId =
        HomeownerAuthSessionUseCase.instance.authenticatedUser?.uid ?? '';

    return ResponsivePage(
      designWidth: HomeownerPublicFabricatorChatPage.designWidth,
      designHeight: HomeownerPublicFabricatorChatPage.designHeight,
      backgroundColor: Theme.of(context).brightness == Brightness.dark
          ? AppColors.darkBackground
          : const Color(0xFFF0F5F3),
      statusBarForegroundColor: Theme.of(context).brightness == Brightness.dark
          ? Colors.white
          : Colors.black,
      resizeToAvoidBottomInset: true,
      builder: (context, data) {
        if (_threadStream == null) {
          return Column(
            children: [
              _buildHeader(
                context,
                data,
                title: _fabricatorName,
                avatarUrl: _avatarUrl,
              ),
              Expanded(
                child: Center(
                  child: Padding(
                    padding: EdgeInsets.all(data.sx(24)),
                    child: Text(
                      'This conversation is not available right now.',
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

        return StreamBuilder<PublicFabricatorContactThreadView?>(
          stream: _threadStream,
          builder: (context, snapshot) {
            final thread = snapshot.data;
            final messages =
                thread?.messages ?? const <PublicFabricatorContactMessage>[];
            if (messages.isNotEmpty) {
              _scrollToBottom();
            }
            return Column(
              children: [
                _buildHeader(
                  context,
                  data,
                  title: thread?.fabricatorName ?? _fabricatorName,
                  avatarUrl: thread?.avatarUrl ?? _avatarUrl,
                ),
                Expanded(
                  child: messages.isEmpty
                      ? Center(
                          child: Padding(
                            padding: EdgeInsets.all(data.sx(24)),
                            child: Text(
                              'Start the conversation with this fabricator.',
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
                          controller: _scrollController,
                          padding: EdgeInsets.fromLTRB(
                            data.sx(20),
                            data.sy(16),
                            data.sx(20),
                            data.sy(10),
                          ),
                          itemCount: messages.length,
                          itemBuilder: (context, index) {
                            final message = messages[index];
                            final isMe = message.senderId == currentUserId;
                            final isImage =
                                message.messageType ==
                                    kBidChatMessageTypeImage &&
                                message.imageBase64.trim().isNotEmpty;
                            Uint8List? imageBytes;
                            if (isImage) {
                              try {
                                imageBytes = base64Decode(message.imageBase64);
                              } catch (_) {}
                            }
                            final visibleText =
                                isImage &&
                                    message.text.trim() ==
                                        kBidChatImagePlaceholderText
                                ? ''
                                : message.text;
                            return Padding(
                              padding: EdgeInsets.only(bottom: data.sy(16)),
                              child: isMe
                                  ? _rightBubble(
                                      data,
                                      text: visibleText,
                                      time: _timeLabel(message.createdAt),
                                      imageBytes: imageBytes,
                                    )
                                  : _leftBubble(
                                      data,
                                      peerTitle:
                                          thread?.fabricatorName ??
                                          _fabricatorName,
                                      message: visibleText,
                                      time: _timeLabel(message.createdAt),
                                      avatarUrl:
                                          thread?.avatarUrl ?? _avatarUrl,
                                      imageBytes: imageBytes,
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
    ResponsivePageData data, {
    required String title,
    required String avatarUrl,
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
              border: Border.all(color: const Color(0xFF4A5565)),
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
                      size: data.sr(22),
                    ),
                  )
                : Icon(
                    Icons.handyman_outlined,
                    color: AppColors.primaryGrStart,
                    size: data.sr(22),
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
    required String peerTitle,
    required String message,
    required String time,
    required String avatarUrl,
    Uint8List? imageBytes,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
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
        SizedBox(width: data.sx(10)),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                peerTitle,
                style: TextStyle(
                  color: isDark ? AppColors.darkText : const Color(0xFF646464),
                  fontSize: data.sp(14).clamp(13.0, 14.0),
                  fontWeight: FontWeight.w500,
                ),
              ),
              SizedBox(height: data.sy(8)),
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
    required String text,
    required String time,
    Uint8List? imageBytes,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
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
              message: text,
              imageBytes: imageBytes,
              textStyle: TextStyle(
                color: isDark ? AppColors.darkText : const Color(0xFF646464),
                fontSize: data.sp(14).clamp(13.0, 14.0),
                fontWeight: FontWeight.w500,
              ),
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
    final hasImage = bytes != null && bytes.isNotEmpty;
    final hasText = message.trim().isNotEmpty;
    if (!hasImage && !hasText) {
      return Text('...', style: textStyle);
    }
    final maxWidth = data.sx(220).clamp(160.0, 280.0);
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final cacheSide = (maxWidth * 2 * dpr).round().clamp(1, 4096);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (hasImage)
          ClipRRect(
            borderRadius: BorderRadius.circular(data.sr(12)),
            child: Image.memory(
              bytes,
              width: maxWidth,
              fit: BoxFit.cover,
              cacheWidth: cacheSide,
              cacheHeight: cacheSide,
              gaplessPlayback: true,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
          ),
        if (hasImage && hasText) SizedBox(height: data.sy(8)),
        if (hasText) Text(message, style: textStyle),
      ],
    );
  }

  Widget _buildComposer(ResponsivePageData data) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canSend =
        _controller.text.trim().isNotEmpty && !_sending && !_sendingPhoto;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        data.sx(20),
        data.sy(15),
        data.sx(20),
        data.bottomOffset + data.sy(12),
      ),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        boxShadow: const [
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
                border: Border.all(
                  color: isDark
                      ? AppColors.darkBorder
                      : const Color(0xFFE6E6E6),
                ),
              ),
              child: Row(
                children: [
                  InkWell(
                    onTap: _sendingPhoto ? null : _pickAndSendPhoto,
                    borderRadius: BorderRadius.circular(data.sr(999)),
                    child: Padding(
                      padding: EdgeInsets.only(right: data.sx(8)),
                      child: _sendingPhoto
                          ? SizedBox(
                              width: data.sr(18),
                              height: data.sr(18),
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.primaryGrStart,
                              ),
                            )
                          : Icon(
                              Icons.attach_file_rounded,
                              size: data.sr(19),
                              color: AppColors.primaryGrStart,
                            ),
                    ),
                  ),
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      onChanged: (_) => setState(() {}),
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      style: TextStyle(
                        color: isDark
                            ? AppColors.darkText
                            : const Color(0xFF646464),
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
                    child: _sending
                        ? SizedBox(
                            width: data.sr(22),
                            height: data.sr(22),
                            child: const CircularProgressIndicator(
                              strokeWidth: 2,
                            ),
                          )
                        : Icon(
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
