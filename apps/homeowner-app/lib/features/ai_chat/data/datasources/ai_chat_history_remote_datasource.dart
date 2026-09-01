import 'package:app/features/ai_chat/domain/entities/ai_chat_message.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AiChatHistoryRemoteDataSource {
  AiChatHistoryRemoteDataSource({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  Future<List<AiChatMessage>> load(String userId) async {
    final snapshot = await _firestore
        .collection('support_threads')
        .doc('homeowner_support_$userId')
        .collection('messages')
        .orderBy('createdAt', descending: true)
        .limit(60)
        .get();

    final messages = snapshot.docs.reversed
        .where((doc) => doc.data()['sourceChannel'] == 'homeowner_ai_assistant')
        .map((doc) {
          final data = doc.data();
          final role =
              data['senderType'] == 'assistant' ||
                  data['senderId'] == 'support_ai'
              ? 'assistant'
              : 'user';
          final rawActions = data['responseActions'];
          return AiChatMessage(
            role: role,
            content: (data['text'] ?? '').toString(),
            responseKind: (data['responseKind'] ?? '').toString(),
            title: (data['responseTitle'] ?? '').toString(),
            subtitle: (data['responseSubtitle'] ?? '').toString(),
            items:
                (data['responseItems'] as List?)
                    ?.map((item) => item.toString())
                    .where((item) => item.trim().isNotEmpty)
                    .toList(growable: false) ??
                const <String>[],
            actions: rawActions is List
                ? rawActions
                      .whereType<Map>()
                      .map((raw) {
                        final action = Map<String, dynamic>.from(raw);
                        return AiChatAction(
                          id: (action['id'] ?? '').toString(),
                          label: (action['label'] ?? '').toString(),
                          type: (action['type'] ?? '').toString(),
                          value: (action['value'] ?? '').toString(),
                        );
                      })
                      .where((action) => action.label.isNotEmpty)
                      .toList(growable: false)
                : const <AiChatAction>[],
            chatId: (data['chatId'] ?? '').toString(),
            ticketId: (data['ticketId'] ?? '').toString(),
            mode: (data['responseMode'] ?? '').toString(),
          );
        })
        .where((message) => message.content.trim().isNotEmpty)
        .toList(growable: false);
    return messages;
  }
}
