import 'package:cloud_firestore/cloud_firestore.dart';

/// Maps [support_threads] documents (homeowner chat + CX desk threads).
class TicketModel {
  TicketModel({
    required this.id,
    this.homeownerId,
    required this.subject,
    required this.statusKey,
    required this.preview,
    this.threadType,
    List<Map<String, dynamic>> messages = const [],
    this.assignedTo,
    this.bidId,
    required this.createdAt,
    required this.updatedAt,
  }) : messages = messages;

  /// Firestore doc id (e.g. `homeowner_support_{uid}` or auto id for CX desk threads).
  final String id;

  /// From `support_threads.homeownerId` when present.
  final String? homeownerId;

  final String subject;

  /// Normalized lowercase: open | pending | resolved | closed | in progress (legacy)
  final String statusKey;

  /// From `lastMessage` snippet.
  final String preview;

  final String? threadType;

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

  static String ticketCodeFromDocId(String docId) {
    const pref = 'homeowner_support_';
    if (docId.startsWith(pref)) {
      final u = docId.substring(pref.length);
      if (u.length <= 12) return 'SUP-${u.toUpperCase()}';
      return 'SUP-${u.substring(0, 8).toUpperCase()}…';
    }
    if (docId.length <= 14) return 'SUP-${docId.toUpperCase()}';
    return 'SUP-${docId.substring(0, 10).toUpperCase()}…';
  }

  static String normalizeStatusKey(dynamic raw) {
    var s =
        raw == null ? 'open' : raw.toString().trim().toLowerCase();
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
    final last =
        (data['lastMessage'] ?? data['preview'] ?? '').toString().trim();
    final rawSubject = data['subject'];
    final subjTrim = rawSubject?.toString().trim() ?? '';
    return TicketModel(
      id: doc.id,
      homeownerId: data['homeownerId']?.toString(),
      subject:
          subjTrim.isNotEmpty ? subjTrim : 'Support Request',
      statusKey: normalizeStatusKey(data['status']),
      preview: last.isEmpty ? 'No messages yet' : last,
      threadType: data['threadType']?.toString(),
      messages:
          List<Map<String, dynamic>>.from(data['messages'] ?? const []),
      assignedTo: data['assignedTo']?.toString(),
      bidId: data['bidId']?.toString(),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ??
          DateTime.fromMillisecondsSinceEpoch(0),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }
}
