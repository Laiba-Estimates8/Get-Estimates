import 'package:app/core/result/result.dart';
import '../entities/messaging_models.dart';

abstract interface class PublicLeadConversation {
  Stream<Result<PublicLeadChatSnapshot>> watchThread(
    String threadId, {
    int limit = 50,
  });
  Future<Result<void>> sendMessage({
    required String threadId,
    required String text,
    String? imageBase64,
  });
  Future<Result<void>> reportConversation({
    required String threadId,
    required String reportedUserId,
    required String reason,
  });
  Future<Result<void>> blockUser(String blockedUserId);
}

class PublicLeadConversationActions {
  const PublicLeadConversationActions(this.repository);
  final PublicLeadConversation repository;
  Stream<Result<PublicLeadChatSnapshot>> watch(String threadId, int limit) =>
      repository.watchThread(threadId, limit: limit);
  Future<Result<void>> send({
    required String threadId,
    required String text,
    String? imageBase64,
  }) => repository.sendMessage(
    threadId: threadId,
    text: text,
    imageBase64: imageBase64,
  );
}
