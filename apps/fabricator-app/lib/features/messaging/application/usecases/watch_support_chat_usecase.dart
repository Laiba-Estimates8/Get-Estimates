import 'package:app/core/result/result.dart';
import 'package:app/features/messaging/domain/entities/messaging_models.dart';
import 'package:app/features/messaging/domain/repositories/support_chat_repository.dart';

class WatchSupportChatUseCase {
  WatchSupportChatUseCase(this._repository);

  final SupportChatRepository _repository;

  Stream<Result<SupportChatSnapshot>> call() {
    return _repository.watchSupportChat();
  }
}
