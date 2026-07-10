import 'package:cloud_firestore/cloud_firestore.dart';

/// Maps [support_threads] documents (homeowner chat + CX desk threads).
class TicketModel {
  TicketModel({
    required this.id,
    this.homeownerId,
    this.fabricatorId,
    required this.subject,
    required this.statusKey,
    required this.preview,
    this.threadType,
    this.requesterRole,
    this.messages = const [],
    this.assignedTo,
    this.bidId,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Firestore doc id (e.g. `homeowner_support_{uid}` or auto id for CX desk threads).
  final String id;

  /// From `support_threads.homeownerId` when present.
  final String? homeownerId;

  /// From `support_threads.fabricatorId` when present.
  final String? fabricatorId;

  final String subject;

  /// Normalized lowercase: open | pending | resolved | closed | in progress (legacy)
  final String statusKey;

  /// From `lastMessage` snippet.
  final String preview;

  final String? threadType;
  final String? requesterRole;

  /// Legacy embedded messages (usually empty — real messages live in subcollection).
  final List<Map<String, dynamic>> messages;

  final String? assignedTo;
  final String? bidId;

  final DateTime createdAt;
  final DateTime updatedAt;

  /// User-facing ticket reference (shown in lists / admin parity).
  String get ticketDisplayCode => ticketCodeFromDocId(id);

  /// Title-case label for KPIs / chips (aligned with CX dashboard).
  String get statusLabel => statusLabelFromKey(statusKey);

  /// Back-compat: CX code compared to `Open`, `In Progress`, …
  String get status => statusLabel;

  bool get isFabricatorSupport =>
      threadType == 'fabricator_support' ||
      (fabricatorId?.trim().isNotEmpty ?? false) ||
      id.startsWith('fabricator_support_');

  bool get isHomeownerSupport =>
      threadType == 'homeowner_support' ||
      (homeownerId?.trim().isNotEmpty ?? false) ||
      id.startsWith('homeowner_support_');

  String get requesterId {
    if (isFabricatorSupport) {
      return fabricatorId?.trim().isNotEmpty == true
          ? fabricatorId!.trim()
          : _requesterFromIdPrefix(id, 'fabricator_support_');
    }
    if (isHomeownerSupport) {
      return homeownerId?.trim().isNotEmpty == true
          ? homeownerId!.trim()
          : _requesterFromIdPrefix(id, 'homeowner_support_');
    }
    return '';
  }

  String get queueLabel {
    if (isFabricatorSupport) return 'Fabricator Support';
    if (isHomeownerSupport) return 'Homeowner Support';
    if (threadType == 'cx_desk') return 'CX Desk';
    return 'Support';
  }

  String get requesterLabel {
    if (isFabricatorSupport) return 'Fabricator';
    if (isHomeownerSupport) return 'Homeowner';
    final normalizedRole = requesterRole?.trim().toLowerCase() ?? '';
    if (normalizedRole.isNotEmpty) {
      return normalizedRole
          .split('_')
          .map(
            (part) => part.isEmpty
                ? part
                : '${part[0].toUpperCase()}${part.substring(1)}',
          )
          .join(' ');
    }
    return 'Customer';
  }

  String get requesterSummary {
    final requester = requesterId;
    if (requester.isEmpty) return requesterLabel;
    return '$requesterLabel • ${_shortUid(requester)}';
  }

  static String ticketCodeFromDocId(String docId) {
    const pref = 'homeowner_support_';
    const fabricatorPref = 'fabricator_support_';
    if (docId.startsWith(pref)) {
      final u = docId.substring(pref.length);
      if (u.length <= 12) return 'SUP-${u.toUpperCase()}';
      return 'SUP-${u.substring(0, 8).toUpperCase()}…';
    }
    if (docId.startsWith(fabricatorPref)) {
      final u = docId.substring(fabricatorPref.length);
      if (u.length <= 12) return 'FAB-${u.toUpperCase()}';
      return 'FAB-${u.substring(0, 8).toUpperCase()}…';
    }
    if (docId.length <= 14) return 'SUP-${docId.toUpperCase()}';
    return 'SUP-${docId.substring(0, 10).toUpperCase()}…';
  }

  static String normalizeStatusKey(dynamic raw) {
    var s = raw == null ? 'open' : raw.toString().trim().toLowerCase();
    if (s.isEmpty) return 'open';
    if (s == 'in progress') return 'pending';
    if (['open', 'pending', 'resolved', 'closed'].contains(s)) {
      return s;
    }
    return 'open';
  }

  static String statusLabelFromKey(String key) {
    switch (key) {
      case 'pending':
        return 'In Progress';
      case 'resolved':
        return 'Resolved';
      case 'closed':
        return 'Closed';
      case 'open':
      default:
        return 'Open';
    }
  }

  factory TicketModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    final last = (data['lastMessage'] ?? data['preview'] ?? '')
        .toString()
        .trim();
    final rawSubject = data['subject'];
    final subjTrim = rawSubject?.toString().trim() ?? '';
    final threadType = data['threadType']?.toString();
    return TicketModel(
      id: doc.id,
      homeownerId: data['homeownerId']?.toString(),
      fabricatorId: data['fabricatorId']?.toString(),
      subject: subjTrim.isNotEmpty
          ? subjTrim
          : _defaultSubject(threadType, doc.id),
      statusKey: normalizeStatusKey(data['status']),
      preview: last.isEmpty ? 'No messages yet' : last,
      threadType: threadType,
      requesterRole: data['requesterRole']?.toString(),
      messages: List<Map<String, dynamic>>.from(data['messages'] ?? const []),
      assignedTo: data['assignedTo']?.toString(),
      bidId: data['bidId']?.toString(),
      createdAt:
          (data['createdAt'] as Timestamp?)?.toDate() ??
          DateTime.fromMillisecondsSinceEpoch(0),
      updatedAt:
          (data['updatedAt'] as Timestamp?)?.toDate() ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }

  static String _defaultSubject(String? threadType, String docId) {
    if (threadType == 'fabricator_support' ||
        docId.startsWith('fabricator_support_')) {
      return 'Fabricator Support';
    }
    if (threadType == 'homeowner_support' ||
        docId.startsWith('homeowner_support_')) {
      return 'Homeowner Support';
    }
    if (threadType == 'cx_desk') {
      return 'CX Desk Ticket';
    }
    return 'Support Request';
  }

  static String _requesterFromIdPrefix(String docId, String prefix) {
    if (!docId.startsWith(prefix)) return '';
    return docId.substring(prefix.length).trim();
  }

  static String _shortUid(String uid) {
    if (uid.length <= 10) return uid;
    return '${uid.substring(0, 6)}…${uid.substring(uid.length - 4)}';
  }
}
