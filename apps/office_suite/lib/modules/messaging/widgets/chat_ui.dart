// Shared chat UI widgets used by both MessagingScreen and HrReachScreen.
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:office_suite/models/chat_models.dart';
import 'package:office_suite/theme/app_theme.dart';
import 'package:intl/intl.dart';
import 'package:video_player/video_player.dart';

// ─── Shared constants ─────────────────────────────────────────────────────────
const kMsgBg = Color(0xFFEDF2F7);
const kInputBg = Color(0xFFF0F2F5);

Future<Map<String, dynamic>?> loadMessagingUserByUid(String uid) async {
  final users = FirebaseFirestore.instance.collection('users');

  final byUid = await users.where('uid', isEqualTo: uid).limit(1).get();
  if (byUid.docs.isNotEmpty) {
    return byUid.docs.first.data();
  }

  final byDocId = await users
      .where(FieldPath.documentId, isEqualTo: uid)
      .limit(1)
      .get();
  if (byDocId.docs.isNotEmpty) {
    return byDocId.docs.first.data();
  }

  return null;
}

// ─── Chat header ──────────────────────────────────────────────────────────────

class ChatHeader extends StatelessWidget {
  const ChatHeader({
    super.key,
    required this.name,
    required this.employeeId,
    required this.role,
    required this.avatarColor,
    this.onBack,
    this.trailing,
  });

  final String name, employeeId, role;
  final Color avatarColor;
  final VoidCallback? onBack;
  final List<Widget>? trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: const Border(
          bottom: BorderSide(color: AppColors.border, width: 1),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          if (onBack != null) ...[
            GestureDetector(
              onTap: onBack,
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.arrow_back_ios_new_rounded,
                  size: 16,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            const SizedBox(width: 10),
          ],
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: avatarColor.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                name.isNotEmpty ? name[0].toUpperCase() : '?',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 17,
                  color: avatarColor,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: AppText.h3, overflow: TextOverflow.ellipsis),
                if (employeeId.isNotEmpty)
                  Text(
                    employeeId,
                    style: AppText.label.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
          ...?trailing,
        ],
      ),
    );
  }
}

class ChatHeaderIcon extends StatelessWidget {
  const ChatHeaderIcon({super.key, required this.icon, this.onTap});
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, size: 18, color: AppColors.textSecondary),
      ),
    );
  }
}

// ─── Chat input bar ───────────────────────────────────────────────────────────

class ChatInputBar extends StatelessWidget {
  const ChatInputBar({
    super.key,
    required this.controller,
    required this.sending,
    required this.onSend,
    required this.onAttach,
  });

  final TextEditingController controller;
  final bool sending;
  final VoidCallback onSend;
  final VoidCallback onAttach;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: const Border(
          top: BorderSide(color: AppColors.border, width: 1),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 4,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: sending ? null : onAttach,
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: kInputBg,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                Icons.add_photo_alternate_outlined,
                size: 18,
                color: sending ? AppColors.textHint : AppColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: kInputBg,
                borderRadius: BorderRadius.circular(22),
              ),
              child: TextField(
                controller: controller,
                maxLines: null,
                minLines: 1,
                keyboardType: TextInputType.multiline,
                style: AppText.body,
                decoration: InputDecoration(
                  hintText: 'Write anything here…',
                  hintStyle: AppText.body.copyWith(color: AppColors.textHint),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                ),
                onSubmitted: (_) => onSend(),
              ),
            ),
          ),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: sending ? null : onSend,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: sending
                    ? AppColors.primary.withValues(alpha: 0.4)
                    : AppColors.primary,
                borderRadius: BorderRadius.circular(21),
              ),
              child: sending
                  ? const Center(
                      child: SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      ),
                    )
                  : const Icon(
                      Icons.send_rounded,
                      size: 18,
                      color: Colors.white,
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Message bubble wrapper (handles side + avatar) ──────────────────────────

class MessageBubble extends StatelessWidget {
  const MessageBubble({
    super.key,
    required this.message,
    required this.mine,
    required this.timeLabel,
    this.peerId,
    this.peerAvatarColor,
    this.peerAvatarIcon,
  });

  final ChatMessageModel message;
  final bool mine;
  final String timeLabel;
  final String? peerId;
  final Color? peerAvatarColor;
  final IconData? peerAvatarIcon;

  @override
  Widget build(BuildContext context) {
    final maxW = MediaQuery.of(context).size.width * 0.65;

    Widget peerAvatar() {
      if (peerId != null) {
        return FutureBuilder<Map<String, dynamic>?>(
          future: loadMessagingUserByUid(peerId!),
          builder: (context, snap) {
            final user = snap.data;
            final name = resolveName(user, peerId!);
            final role = (user?['role'] ?? '').toString();
            final color = peerAvatarColor ?? roleColor(role);
            return _AvatarCircle(
              label: name.isNotEmpty ? name[0].toUpperCase() : '?',
              color: color,
            );
          },
        );
      }
      return _AvatarCircle(
        icon: peerAvatarIcon ?? Icons.person,
        color: peerAvatarColor ?? AppColors.textSecondary,
      );
    }

    if (mine) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            BubbleContent(
              message: message,
              mine: true,
              timeLabel: timeLabel,
              maxW: maxW,
            ),
            const SizedBox(width: 8),
            _AvatarCircle(icon: Icons.person, color: AppColors.primary),
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          peerAvatar(),
          const SizedBox(width: 8),
          BubbleContent(
            message: message,
            mine: false,
            timeLabel: timeLabel,
            maxW: maxW,
          ),
        ],
      ),
    );
  }
}

class _AvatarCircle extends StatelessWidget {
  const _AvatarCircle({required this.color, this.label, this.icon});
  final Color color;
  final String? label;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        shape: BoxShape.circle,
      ),
      child: Center(
        child: label != null
            ? Text(
                label!,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              )
            : Icon(icon!, size: 14, color: color),
      ),
    );
  }
}

// ─── Bubble content ───────────────────────────────────────────────────────────

class BubbleContent extends StatelessWidget {
  const BubbleContent({
    super.key,
    required this.message,
    required this.mine,
    required this.timeLabel,
    required this.maxW,
  });

  final ChatMessageModel message;
  final bool mine;
  final String timeLabel;
  final double maxW;

  @override
  Widget build(BuildContext context) {
    final bg = mine ? AppColors.primary : AppColors.surface;
    final fg = mine ? Colors.white : AppColors.textPrimary;

    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxW),
      child: Container(
        padding: message.messageType == 'image'
            ? EdgeInsets.zero
            : const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(mine ? 16 : 3),
            bottomRight: Radius.circular(mine ? 3 : 16),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: mine ? 0.12 : 0.05),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
          border: mine
              ? null
              : Border.all(color: AppColors.border.withValues(alpha: 0.6)),
        ),
        child: Column(
          crossAxisAlignment: mine
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          children: [
            if (message.messageType == 'text')
              Text(message.text ?? '', style: AppText.body.copyWith(color: fg))
            else if (message.messageType == 'image' && message.mediaUrl != null)
              ClipRRect(
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(16),
                  topRight: const Radius.circular(16),
                  bottomLeft: Radius.circular(mine ? 16 : 3),
                  bottomRight: Radius.circular(mine ? 3 : 16),
                ),
                child: Image.network(
                  message.mediaUrl!,
                  height: 200,
                  fit: BoxFit.cover,
                ),
              )
            else if (message.messageType == 'video')
              Padding(
                padding: const EdgeInsets.all(10),
                child: ChatVideoPlayer(url: message.mediaUrl, mine: mine),
              ),
            if (message.messageType != 'image') ...[
              const SizedBox(height: 4),
              _TimeLabel(label: timeLabel, mine: mine),
            ] else
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 8, 6),
                child: _TimeLabel(label: timeLabel, mine: mine),
              ),
          ],
        ),
      ),
    );
  }
}

class _TimeLabel extends StatelessWidget {
  const _TimeLabel({required this.label, required this.mine});
  final String label;
  final bool mine;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: AppText.label.copyWith(
        color: mine ? Colors.white.withValues(alpha: 0.65) : AppColors.textHint,
        fontSize: 10,
      ),
    );
  }
}

// ─── Date separator ───────────────────────────────────────────────────────────

class DateSeparator extends StatelessWidget {
  const DateSeparator({super.key, required this.date});
  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final d = DateTime(date.year, date.month, date.day);

    String label;
    if (d == today) {
      label = 'Today';
    } else if (d == today.subtract(const Duration(days: 1))) {
      label = 'Yesterday';
    } else {
      label = DateFormat('d MMMM yyyy').format(date);
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Row(
        children: [
          const Expanded(child: Divider(thickness: 1)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.border),
              ),
              child: Text(
                label,
                style: AppText.label.copyWith(color: AppColors.textSecondary),
              ),
            ),
          ),
          const Expanded(child: Divider(thickness: 1)),
        ],
      ),
    );
  }
}

// ─── Thread tile ──────────────────────────────────────────────────────────────

class ThreadTile extends StatelessWidget {
  const ThreadTile({
    super.key,
    required this.name,
    required this.role,
    required this.preview,
    required this.time,
    required this.unread,
    required this.selected,
    required this.onTap,
    this.trailing,
  });

  final String name, role, preview, time;
  final int unread;
  final bool selected;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final avatarColor = roleColor(role);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
        margin: const EdgeInsets.fromLTRB(10, 5, 10, 0),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary.withValues(alpha: 0.10)
              : const Color(0xFFF8FAF9),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected
                ? AppColors.primary.withValues(alpha: 0.65)
                : AppColors.border,
          ),
          boxShadow: selected
              ? const [
                  BoxShadow(
                    color: Color(0x164A8B6D),
                    blurRadius: 14,
                    offset: Offset(0, 5),
                  ),
                ]
              : null,
        ),
        child: Row(
          children: [
            Stack(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: avatarColor.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      name.isNotEmpty ? name[0].toUpperCase() : '?',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 18,
                        color: avatarColor,
                      ),
                    ),
                  ),
                ),
                if (unread > 0)
                  Positioned(
                    right: 0,
                    top: 0,
                    child: Container(
                      width: 12,
                      height: 12,
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.white,
                            blurRadius: 2,
                            spreadRadius: 1,
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          name,
                          style: AppText.body.copyWith(
                            fontWeight: unread > 0
                                ? FontWeight.w700
                                : FontWeight.w600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        time,
                        style: AppText.label.copyWith(
                          color: unread > 0
                              ? AppColors.primary
                              : AppColors.textHint,
                          fontWeight: unread > 0
                              ? FontWeight.w700
                              : FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          preview,
                          style: AppText.bodySmall.copyWith(
                            color: unread > 0
                                ? AppColors.textPrimary
                                : AppColors.textSecondary,
                            fontWeight: unread > 0
                                ? FontWeight.w500
                                : FontWeight.w400,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (trailing != null)
                        trailing!
                      else if (unread > 0)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '$unread',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Video player ─────────────────────────────────────────────────────────────

class ChatVideoPlayer extends StatefulWidget {
  const ChatVideoPlayer({super.key, required this.url, required this.mine});
  final String? url;
  final bool mine;

  @override
  State<ChatVideoPlayer> createState() => _ChatVideoPlayerState();
}

class _ChatVideoPlayerState extends State<ChatVideoPlayer> {
  VideoPlayerController? _controller;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    final url = widget.url;
    if (url != null && url.isNotEmpty) {
      _controller = VideoPlayerController.networkUrl(Uri.parse(url))
        ..initialize().then((_) {
          if (!mounted) return;
          setState(() => _ready = true);
        });
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_controller == null) {
      return const Text('Video unavailable', style: AppText.bodySmall);
    }
    if (!_ready) {
      return const SizedBox(
        height: 160,
        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: AspectRatio(
            aspectRatio: _controller!.value.aspectRatio == 0
                ? 16 / 9
                : _controller!.value.aspectRatio,
            child: VideoPlayer(_controller!),
          ),
        ),
        const SizedBox(height: 6),
        GestureDetector(
          onTap: () {
            final c = _controller!;
            c.value.isPlaying ? c.pause() : c.play();
            setState(() {});
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: widget.mine
                  ? Colors.white.withValues(alpha: 0.15)
                  : AppColors.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  _controller!.value.isPlaying
                      ? Icons.pause_rounded
                      : Icons.play_arrow_rounded,
                  size: 16,
                  color: widget.mine ? Colors.white : AppColors.primary,
                ),
                const SizedBox(width: 6),
                Text(
                  _controller!.value.isPlaying ? 'Pause' : 'Play',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: widget.mine ? Colors.white : AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// ─── Helper functions ─────────────────────────────────────────────────────────

String resolveName(Map<String, dynamic>? user, String fallback) {
  if (user == null) return fallback;
  final full = (user['fullName'] ?? '').toString().trim();
  if (full.isNotEmpty) return full;
  final n = (user['name'] ?? '').toString().trim();
  if (n.isNotEmpty) return n;
  final e = (user['employeeId'] ?? '').toString().trim();
  if (e.isNotEmpty) return e;
  return fallback;
}

String fmtTime(DateTime dt, DateFormat dateFmt) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final d = DateTime(dt.year, dt.month, dt.day);
  if (d == today) return DateFormat('hh:mm a').format(dt);
  if (d == today.subtract(const Duration(days: 1))) return 'Yesterday';
  return dateFmt.format(dt);
}

bool sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

Color roleColor(String role) {
  switch (role.trim().toLowerCase()) {
    case 'superadmin':
    case 'cto':
    case 'admin':
      return const Color(0xFF1D4ED8);
    case 'salesmanager':
      return const Color(0xFF059669);
    case 'fse':
      return const Color(0xFFD97706);
    case 'hr':
      return const Color(0xFF7C3AED);
    case 'qc':
      return const Color(0xFF0891B2);
    case 'cx':
      return const Color(0xFFBE185D);
    case 'mag':
    case 'magmanager':
      return const Color(0xFF0369A1);
    case 'vettingofficer':
      return const Color(0xFFB45309);
    case 'financeaccounts':
      return const Color(0xFF6D28D9);
    case 'technologydevelopment':
      return const Color(0xFF475569);
    default:
      return AppColors.primary;
  }
}
