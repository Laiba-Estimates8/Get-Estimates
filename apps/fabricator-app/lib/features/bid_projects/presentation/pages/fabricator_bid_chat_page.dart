import 'dart:convert';
import 'dart:typed_data';

import 'package:app/core/di/injector.dart';
import 'package:app/core/router/app_router.dart';
import 'package:app/core/router/route_payloads.dart';
import 'package:app/core/theme/app_colors.dart';
import 'package:app/features/bid_projects/domain/entities/bid_project_models.dart';
import 'package:app/features/bid_projects/domain/repositories/bid_projects_repository.dart';
import 'package:app/features/bid_projects/presentation/cubit/bid_chat_cubit.dart';
import 'package:app/shared/widgets/responsive_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

class FabricatorBidChatPage extends StatefulWidget {
  const FabricatorBidChatPage({super.key, required this.payload});

  static const designWidth = 375.0;
  static const designHeight = 812.0;

  final BidChatRoutePayload payload;

  @override
  State<FabricatorBidChatPage> createState() => _FabricatorBidChatPageState();
}

class _FabricatorBidChatPageState extends State<FabricatorBidChatPage> {
  static const _msgTypeImage = 'image';
  static const _photoPlaceholder = 'Photo';

  final TextEditingController _controller = TextEditingController();
  final ScrollController _scroll = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) {
        return;
      }
      _scroll.jumpTo(_scroll.position.maxScrollExtent);
    });
  }

  Future<void> _send(BuildContext context) async {
    final text = _controller.text.trim();
    if (text.isEmpty) {
      return;
    }
    _controller.clear();
    setState(() {});
    await context.read<BidChatCubit>().send(text);
  }

  String _timeLabel(DateTime? createdAt) {
    if (createdAt == null) {
      return '';
    }
    return DateFormat.jm().format(createdAt);
  }

  @override
  Widget build(BuildContext context) {
    final mutedText = AppColors.isDark(context)
        ? AppColors.darkMutedText
        : const Color(0xFF6A6A6A);

    return BlocProvider(
      create: (_) => getIt<BidChatCubit>()
        ..initialize(
          bidProjectId: widget.payload.bidProjectId,
          vendorId: widget.payload.vendorId,
          peerTitle: widget.payload.peerTitle,
        ),
      child: ResponsivePage(
        designWidth: FabricatorBidChatPage.designWidth,
        designHeight: FabricatorBidChatPage.designHeight,
        backgroundColor: const Color(0xFFF0F5F3),
        statusBarForegroundColor: Colors.black,
        builder: (context, data) {
          return BlocConsumer<BidChatCubit, BidChatState>(
            listener: (context, state) {
              if (state.canChat && state.messages.isNotEmpty) {
                _scrollToBottom();
              }
              final error = state.error;
              if (error != null && error.isNotEmpty) {
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text(error)));
              }
            },
            builder: (context, state) {
              final access = state.access;
              final uid = access?.currentUserId ?? '';
              final peerTitle = access?.peerTitle ?? widget.payload.peerTitle;

              if (state.loading && access == null) {
                return const Center(child: CircularProgressIndicator());
              }

              if (!state.canChat) {
                return _buildBidChatAccessGate(
                  context: context,
                  data: data,
                  title: _gateTitle(access?.availability),
                  message: _gateMessage(access?.availability),
                  mutedText: mutedText,
                );
              }

              return Column(
                children: [
                  _buildBidChatHeader(
                    context,
                    data,
                    peerTitle,
                    onReport: () => _reportConversation(access!),
                    onBlock: () => _blockHomeowner(access!),
                  ),
                  Expanded(
                    child: ListView.builder(
                      controller: _scroll,
                      padding: EdgeInsets.fromLTRB(
                        data.sx(20),
                        data.sy(20),
                        data.sx(20),
                        data.sy(10),
                      ),
                      itemCount: state.messages.length,
                      itemBuilder: (context, i) {
                        final message = state.messages[i];
                        final rawText = message.text;
                        final b64 = message.imageBase64;
                        final isImage =
                            message.messageType == _msgTypeImage &&
                            b64.isNotEmpty;
                        Uint8List? imageBytes;
                        if (isImage) {
                          try {
                            imageBytes = base64Decode(b64);
                          } catch (_) {}
                        }
                        final hideCaption =
                            isImage && rawText.trim() == _photoPlaceholder;
                        final textForBubble = hideCaption ? '' : rawText;
                        final isMe = message.senderId == uid;
                        return Padding(
                          padding: EdgeInsets.only(bottom: data.sy(20)),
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
                                  peerTitle: peerTitle,
                                  message: textForBubble,
                                  imageBytes: imageBytes,
                                  time: _timeLabel(message.createdAt),
                                ),
                        );
                      },
                    ),
                  ),
                  _buildComposer(context, data, sending: state.sending),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _reportConversation(FabricatorBidChatAccess access) async {
    final reason = await showDialog<String>(
      context: context,
      builder: (context) {
        final controller = TextEditingController();
        return AlertDialog(
          title: const Text('Report conversation'),
          content: TextField(
            controller: controller,
            maxLength: 160,
            minLines: 2,
            maxLines: 4,
            decoration: const InputDecoration(hintText: 'Describe the concern'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(controller.text),
              child: const Text('Submit'),
            ),
          ],
        );
      },
    );
    if (reason == null || !mounted) return;
    try {
      await getIt<FabricatorBidProjectsRepositoryContract>()
          .reportBidConversation(
            bidProjectId: access.bidProjectId,
            homeownerId: access.homeownerId,
            reason: reason,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Report submitted for review.')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('The report could not be submitted.')),
        );
      }
    }
  }

  Future<void> _blockHomeowner(FabricatorBidChatAccess access) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Block homeowner?'),
        content: const Text('New messages between you will be blocked.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Block'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await getIt<FabricatorBidProjectsRepositoryContract>().blockBidHomeowner(
        access.homeownerId,
      );
      if (mounted) context.pop();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('This user could not be blocked.')),
        );
      }
    }
  }

  String _gateTitle(BidChatAvailability? availability) {
    switch (availability) {
      case BidChatAvailability.requiresSignIn:
        return 'Sign in to access this chat.';
      case BidChatAvailability.forbidden:
        return 'This conversation is not available.';
      case BidChatAvailability.invalidRoute:
        return 'This conversation is not available.';
      case BidChatAvailability.available:
      case null:
        return 'Chat';
    }
  }

  String _gateMessage(BidChatAvailability? availability) {
    switch (availability) {
      case BidChatAvailability.requiresSignIn:
        return 'Sign in to see your message thread.';
      case BidChatAvailability.forbidden:
        return 'This chat is available for Fabricator accounts only.';
      case BidChatAvailability.invalidRoute:
        return 'This conversation is not available.';
      case BidChatAvailability.available:
      case null:
        return 'This conversation is not available.';
    }
  }

  Widget _leftBubble(
    ResponsivePageData data, {
    required String peerTitle,
    required String message,
    Uint8List? imageBytes,
    required String time,
  }) {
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
          child: Icon(
            Icons.person_rounded,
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
                  color: const Color(0xFF646464),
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
              textStyle: TextStyle(
                color: const Color(0xFF646464),
                fontSize: data.sp(14).clamp(13.0, 14.0),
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
    );
  }

  Widget _bubbleBody(
    ResponsivePageData data, {
    required String message,
    Uint8List? imageBytes,
    required TextStyle textStyle,
  }) {
    final hasImage = imageBytes != null && imageBytes.isNotEmpty;
    final hasText = message.trim().isNotEmpty;
    if (!hasImage && !hasText) {
      return Text('…', style: textStyle);
    }
    final maxWidth = data.sx(220).clamp(160.0, 280.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (hasImage)
          ClipRRect(
            borderRadius: BorderRadius.circular(data.sr(12)),
            child: Image.memory(
              imageBytes,
              width: maxWidth,
              fit: BoxFit.cover,
              gaplessPlayback: true,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
          ),
        if (hasImage && hasText) SizedBox(height: data.sy(8)),
        if (hasText) Text(message, style: textStyle),
      ],
    );
  }

  Widget _buildComposer(
    BuildContext context,
    ResponsivePageData data, {
    required bool sending,
  }) {
    final canSend = _controller.text.trim().isNotEmpty && !sending;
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
                      onSubmitted: (_) => _send(context),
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
                    onTap: canSend ? () => _send(context) : null,
                    child: sending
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
      _buildBidChatHeader(context, data, title, fallbackRoute: fallbackRoute),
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
  VoidCallback? onReport,
  VoidCallback? onBlock,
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
            if (context.canPop()) {
              context.pop();
              return;
            }
            context.goNamed(fallbackRoute ?? AppRouter.fabricatorMessages);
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
        if (onReport != null && onBlock != null)
          PopupMenuButton<String>(
            tooltip: 'Conversation safety',
            onSelected: (value) => value == 'report' ? onReport() : onBlock(),
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: 'report',
                child: Text('Report conversation'),
              ),
              PopupMenuItem(value: 'block', child: Text('Block homeowner')),
            ],
          ),
      ],
    ),
  );
}
