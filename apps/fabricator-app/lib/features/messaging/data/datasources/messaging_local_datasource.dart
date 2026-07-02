import 'package:app/features/messaging/data/models/message_inbox_thread_local_model.dart';
import 'package:app/features/messaging/data/models/support_chat_message_local_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MessagingLocalDataSource {
  static const _inboxPrefix = 'messaging.cachedInbox.';
  static const _supportPrefix = 'messaging.cachedSupport.';

  Future<List<MessageInboxThreadLocalModel>> loadInbox(String uid) async {
    final preferences = await SharedPreferences.getInstance();
    return MessageInboxThreadLocalModel.decodeList(
      preferences.getString('$_inboxPrefix$uid'),
    );
  }

  Future<void> saveInbox(
    String uid,
    List<MessageInboxThreadLocalModel> models,
  ) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      '$_inboxPrefix$uid',
      MessageInboxThreadLocalModel.encodeList(models),
    );
  }

  Future<List<SupportChatMessageLocalModel>> loadSupportMessages(
    String uid,
  ) async {
    final preferences = await SharedPreferences.getInstance();
    return SupportChatMessageLocalModel.decodeList(
      preferences.getString('$_supportPrefix$uid'),
    );
  }

  Future<void> saveSupportMessages(
    String uid,
    List<SupportChatMessageLocalModel> models,
  ) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      '$_supportPrefix$uid',
      SupportChatMessageLocalModel.encodeList(models),
    );
  }
}
