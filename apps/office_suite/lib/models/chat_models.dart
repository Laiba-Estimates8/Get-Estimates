import 'package:cloud_firestore/cloud_firestore.dart';

enum ChatThreadType { employee, hr }

enum HrThreadStatus { open, claimed, closed }

class ChatThreadModel {
  const ChatThreadModel({
    required this.id,
    required this.threadType,
    required this.participants,
    required this.participantRoles,
    this.starredBy = const [],
    this.hiddenFor = const [],
    required this.lastMessage,
    required this.unreadCounts,
    this.unreadRequester = 0,
    this.unreadHr = 0,
    this.requesterId,
    this.requesterRole,
    this.requesterName,
    this.assignedHrId,
    this.assignedHrName,
    this.status,
    required this.createdAt,
    required this.updatedAt,
    this.closedAt,
    this.closedBy,
  });

  final String id;
  final ChatThreadType threadType;
  final List<String> participants;
  final Map<String, String> participantRoles;
  final List<String> starredBy;
  final List<String> hiddenFor;
  final String lastMessage;
  final Map<String, int> unreadCounts;
  final int unreadRequester;
  final int unreadHr;

  final String? requesterId;
  final String? requesterRole;
  final String? requesterName;
  final String? assignedHrId;
  final String? assignedHrName;
  final HrThreadStatus? status;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? closedAt;
  final String? closedBy;

  factory ChatThreadModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};
    final rawType = (data['threadType'] ?? 'employee').toString();
    final type = rawType == 'hr' ? ChatThreadType.hr : ChatThreadType.employee;

    final rawParticipants = (data['participants'] as List?) ?? const [];
    final participants = rawParticipants.map((e) => e.toString()).toList();

    final rawRoles =
        (data['participantRoles'] as Map<String, dynamic>?) ??
        <String, dynamic>{};
    final starredBy = ((data['starredBy'] as List?) ?? const [])
        .map((e) => e.toString())
        .toList();
    final hiddenFor = ((data['hiddenFor'] as List?) ?? const [])
        .map((e) => e.toString())
        .toList();
    final rawUnread =
        (data['unreadCounts'] as Map<String, dynamic>?) ?? <String, dynamic>{};
    final unreadCounts = rawUnread.map(
      (k, v) => MapEntry(k, (v as num?)?.toInt() ?? 0),
    );

    final participantRoles = rawRoles.map(
      (k, v) => MapEntry(k, v?.toString() ?? ''),
    );

    final rawStatus = (data['status'] ?? '').toString();
    HrThreadStatus? status;
    if (rawStatus == 'open') status = HrThreadStatus.open;
    if (rawStatus == 'claimed') status = HrThreadStatus.claimed;
    if (rawStatus == 'closed') status = HrThreadStatus.closed;

    return ChatThreadModel(
      id: doc.id,
      threadType: type,
      participants: participants,
      participantRoles: participantRoles,
      starredBy: starredBy,
      hiddenFor: hiddenFor,
      lastMessage: (data['lastMessage'] ?? '').toString(),
      unreadCounts: unreadCounts,
      unreadRequester: (data['unreadRequester'] as num?)?.toInt() ?? 0,
      unreadHr: (data['unreadHr'] as num?)?.toInt() ?? 0,
      requesterId: data['requesterId']?.toString(),
      requesterRole: data['requesterRole']?.toString(),
      requesterName: data['requesterName']?.toString(),
      assignedHrId: data['assignedHrId']?.toString(),
      assignedHrName: data['assignedHrName']?.toString(),
      status: status,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      closedAt: (data['closedAt'] as Timestamp?)?.toDate(),
      closedBy: data['closedBy']?.toString(),
    );
  }
}

class ChatMessageModel {
  const ChatMessageModel({
    required this.id,
    required this.senderId,
    required this.senderRole,
    required this.messageType,
    this.text,
    this.mediaUrl,
    this.mediaMime,
    this.seenBy = const [],
    this.seenAt,
    required this.createdAt,
  });

  final String id;
  final String senderId;
  final String senderRole;
  final String messageType; // text | image | video
  final String? text;
  final String? mediaUrl;
  final String? mediaMime;
  final List<String> seenBy;
  final DateTime? seenAt;
  final DateTime createdAt;

  factory ChatMessageModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};
    return ChatMessageModel(
      id: doc.id,
      senderId: (data['senderId'] ?? '').toString(),
      senderRole: (data['senderRole'] ?? '').toString(),
      messageType: (data['messageType'] ?? 'text').toString(),
      text: data['text']?.toString(),
      mediaUrl: data['mediaUrl']?.toString(),
      mediaMime: data['mediaMime']?.toString(),
      seenBy: ((data['seenBy'] as List?) ?? const [])
          .map((e) => e.toString())
          .toList(),
      seenAt: (data['seenAt'] as Timestamp?)?.toDate(),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}
