import 'package:app/core/result/result.dart';
import 'package:app/features/messaging/domain/entities/messaging_models.dart';

abstract class SupportChatRepository {
  Stream<Result<SupportChatSnapshot>> watchSupportChat();

  Future<Result<void>> sendMessage(String text);
}
