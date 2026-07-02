import 'package:app/core/result/result.dart';
import 'package:app/features/messaging/domain/entities/messaging_models.dart';

abstract class MessagingRepository {
  Stream<Result<MessagesInboxSnapshot>> watchInbox();
}
