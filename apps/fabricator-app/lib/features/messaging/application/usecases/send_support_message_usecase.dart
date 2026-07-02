import 'package:app/core/result/result.dart';
import 'package:app/features/messaging/domain/repositories/support_chat_repository.dart';

class SendSupportMessageUseCase {
  SendSupportMessageUseCase(this._repository);

  final SupportChatRepository _repository;

  Future<Result<void>> call(String text) {
    return _repository.sendMessage(text);
  }
}
