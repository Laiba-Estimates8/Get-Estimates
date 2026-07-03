import 'dart:convert';

import 'package:app/features/messaging/domain/entities/messaging_models.dart';

class SupportChatMessageLocalModel {
  const SupportChatMessageLocalModel({
    required this.id,
    required this.senderId,
    required this.text,
    required this.createdAtMs,
  });

  final String id;
  final String senderId;
  final String text;
  final int? createdAtMs;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'senderId': senderId,
      'text': text,
      'createdAtMs': createdAtMs,
    };
  }

  static String encodeList(List<SupportChatMessageLocalModel> models) {
    return jsonEncode(models.map((model) => model.toJson()).toList());
  }

  static List<SupportChatMessageLocalModel> decodeList(String? raw) {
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
          (item) => SupportChatMessageLocalModel(
            id: item['id']?.toString() ?? '',
            senderId: item['senderId']?.toString() ?? '',
            text: item['text']?.toString() ?? '',
            createdAtMs: item['createdAtMs'] is int
                ? item['createdAtMs'] as int
                : int.tryParse('${item['createdAtMs']}'),
          ),
        )
        .toList(growable: false);
  }

  SupportChatMessage toEntity() {
    return SupportChatMessage(
      id: id,
      senderId: senderId,
      text: text,
      createdAt: createdAtMs == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(createdAtMs!),
    );
  }

  static SupportChatMessageLocalModel fromEntity(SupportChatMessage entity) {
    return SupportChatMessageLocalModel(
      id: entity.id,
      senderId: entity.senderId,
      text: entity.text,
      createdAtMs: entity.createdAt?.millisecondsSinceEpoch,
    );
  }
}
