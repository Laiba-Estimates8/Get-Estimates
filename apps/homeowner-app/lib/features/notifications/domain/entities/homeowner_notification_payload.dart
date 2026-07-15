enum HomeownerNotificationAction {
  unknown,
  estimateSaved,
  projectPosted,
  fabricatorChat,
  supportChat,
  bidReceived,
  storyReply,
  storyReaction,
}

const kHomeownerNotificationActionKey = 'action';
const kHomeownerEstimateHighlightIdArg = 'highlightId';

HomeownerNotificationAction parseHomeownerNotificationAction(String? raw) {
  switch (raw?.trim()) {
    case 'estimate_saved':
      return HomeownerNotificationAction.estimateSaved;
    case 'project_posted':
      return HomeownerNotificationAction.projectPosted;
    case 'fabricator_chat':
      return HomeownerNotificationAction.fabricatorChat;
    case 'support_chat':
      return HomeownerNotificationAction.supportChat;
    case 'bid_received':
      return HomeownerNotificationAction.bidReceived;
    case 'story_reply':
      return HomeownerNotificationAction.storyReply;
    case 'story_reaction':
      return HomeownerNotificationAction.storyReaction;
    default:
      return HomeownerNotificationAction.unknown;
  }
}

String homeownerNotificationActionValue(HomeownerNotificationAction action) {
  switch (action) {
    case HomeownerNotificationAction.estimateSaved:
      return 'estimate_saved';
    case HomeownerNotificationAction.projectPosted:
      return 'project_posted';
    case HomeownerNotificationAction.fabricatorChat:
      return 'fabricator_chat';
    case HomeownerNotificationAction.supportChat:
      return 'support_chat';
    case HomeownerNotificationAction.bidReceived:
      return 'bid_received';
    case HomeownerNotificationAction.storyReply:
      return 'story_reply';
    case HomeownerNotificationAction.storyReaction:
      return 'story_reaction';
    case HomeownerNotificationAction.unknown:
      return '';
  }
}

class HomeownerNotificationPayload {
  HomeownerNotificationPayload._(this._data);

  factory HomeownerNotificationPayload.fromMap(Map<String, dynamic> data) {
    return HomeownerNotificationPayload._(Map<String, dynamic>.from(data));
  }

  final Map<String, dynamic> _data;

  Map<String, dynamic> toMap() => Map<String, dynamic>.from(_data);

  HomeownerNotificationAction get action => parseHomeownerNotificationAction(
    _data[kHomeownerNotificationActionKey]?.toString(),
  );

  String get bidProjectId => (_data['bidProjectId'] ?? '').toString().trim();

  String get vendorId => (_data['vendorId'] ?? '').toString().trim();

  String get peerTitle => (_data['peerTitle'] ?? 'Chat').toString();

  String get storyId => (_data['storyId'] ?? '').toString().trim();

  String get ownerId => (_data['ownerId'] ?? '').toString().trim();

  static Map<String, dynamic> fabricatorChat({
    required String bidProjectId,
    required String vendorId,
    required String peerTitle,
  }) {
    return {
      kHomeownerNotificationActionKey: homeownerNotificationActionValue(
        HomeownerNotificationAction.fabricatorChat,
      ),
      'bidProjectId': bidProjectId,
      'vendorId': vendorId,
      'peerTitle': peerTitle,
    };
  }

  static Map<String, dynamic> supportChat() {
    return {
      kHomeownerNotificationActionKey: homeownerNotificationActionValue(
        HomeownerNotificationAction.supportChat,
      ),
    };
  }
}
