import 'package:cloud_firestore/cloud_firestore.dart';

class TicketModel {
  final String id;
  final String? customerId;
  final String subject;
  final String status; // Open, In Progress, Resolved, Closed
  final List<Map<String, dynamic>> messages;
  final String? assignedTo;
  final String? bidId;
  final DateTime createdAt;
  final DateTime updatedAt;

  TicketModel({
    required this.id,
    this.customerId,
    required this.subject,
    required this.status,
    this.messages = const [],
    this.assignedTo,
    this.bidId,
    required this.createdAt,
    required this.updatedAt,
  });

  factory TicketModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return TicketModel(
      id: doc.id,
      customerId: data['customerId'],
      subject: data['subject'] ?? '',
      status: data['status'] ?? 'Open',
      messages: List<Map<String, dynamic>>.from(data['messages'] ?? []),
      assignedTo: data['assignedTo'],
      bidId: data['bidId'],
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'customerId': customerId,
      'subject': subject,
      'status': status,
      'messages': messages,
      'assignedTo': assignedTo,
      'bidId': bidId,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }
}
