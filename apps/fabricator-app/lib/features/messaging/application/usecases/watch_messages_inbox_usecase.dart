import 'package:app/core/result/result.dart';
import 'package:app/features/messaging/domain/entities/messaging_models.dart';
import 'package:app/features/messaging/domain/repositories/messaging_repository.dart';

class WatchMessagesInboxUseCase {
  WatchMessagesInboxUseCase(this._repository);

  final MessagingRepository _repository;

  Stream<Result<MessagesInboxSnapshot>> call() {
    return _repository.watchInbox();
  }
}
