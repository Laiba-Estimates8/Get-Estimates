import 'dart:convert';

import 'package:app/features/messaging/domain/entities/messaging_models.dart';

class MessageInboxThreadLocalModel {
  const MessageInboxThreadLocalModel({
    required this.threadId,
    required this.type,
    required this.title,
    required this.sender,
    required this.preview,
    required this.updatedAtMs,
    required this.unread,
    required this.unreadCount,
    this.bidProjectId,
    this.peerTitle,
  });

  final String threadId;
  final String type;
  final String title;
  final String sender;
  final String preview;
  final int? updatedAtMs;
  final bool unread;
  final int unreadCount;
  final String? bidProjectId;
  final String? peerTitle;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'threadId': threadId,
      'type': type,
      'title': title,
      'sender': sender,
      'preview': preview,
      'updatedAtMs': updatedAtMs,
      'unread': unread,
      'unreadCount': unreadCount,
      'bidProjectId': bidProjectId,
      'peerTitle': peerTitle,
    };
  }

  static String encodeList(List<MessageInboxThreadLocalModel> models) {
    return jsonEncode(models.map((model) => model.toJson()).toList());
  }

  static List<MessageInboxThreadLocalModel> decodeList(String? raw) {
    if (raw == null || raw.isEmpty) {
      return const [];
    }
    final decoded = jsonDecode(raw);
    if (decoded is! List) {
      return const [];
    }
    return decoded
        .whereType<Map>()
        .map(
          (item) => MessageInboxThreadLocalModel(
            threadId: item['threadId']?.toString() ?? '',
            type: item['type']?.toString() ?? 'support',
            title: item['title']?.toString() ?? '',
            sender: item['sender']?.toString() ?? '',
            preview: item['preview']?.toString() ?? '',
            updatedAtMs: item['updatedAtMs'] is int
                ? item['updatedAtMs'] as int
                : int.tryParse('${item['updatedAtMs']}'),
            unread: item['unread'] == true,
            unreadCount: item['unreadCount'] is int
                ? item['unreadCount'] as int
                : int.tryParse('${item['unreadCount']}') ?? 0,
            bidProjectId: item['bidProjectId']?.toString(),
            peerTitle: item['peerTitle']?.toString(),
          ),
        )
        .toList(growable: false);
  }

  MessageInboxThread toEntity() {
    return MessageInboxThread(
      threadId: threadId,
      type: type == 'bid' ? MessagingThreadType.bid : MessagingThreadType.support,
      title: title,
      sender: sender,
      preview: preview,
      updatedAt: updatedAtMs == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(updatedAtMs!),
      unread: unread,
      unreadCount: unreadCount,
      bidProjectId: bidProjectId,
      peerTitle: peerTitle,
    );
  }

  static MessageInboxThreadLocalModel fromEntity(MessageInboxThread entity) {
    return MessageInboxThreadLocalModel(
      threadId: entity.threadId,
      type: entity.type == MessagingThreadType.bid ? 'bid' : 'support',
      title: entity.title,
      sender: entity.sender,
      preview: entity.preview,
      updatedAtMs: entity.updatedAt?.millisecondsSinceEpoch,
      unread: entity.unread,
      unreadCount: entity.unreadCount,
      bidProjectId: entity.bidProjectId,
      peerTitle: entity.peerTitle,
    );
  }
}
