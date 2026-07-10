import 'package:cloud_firestore/cloud_firestore.dart';

class VettingRequestModel {
  final String id;
  final String? leadId;
  final String? taskId;
  final String status; // Pending, In Progress, Completed
  final String? clientName;
  final String? clientPhone;
  final String? siteAddress;
  final DateTime? availabilityDate;
  final String? availabilityFrom;
  final String? availabilityTill;
  final double? vettingCharges;
  final String? vettingNote;
  final double? grossAmount;
  final double? discountAmount;
  final double? netPayable;
  final String? receiptNumber;
  final String? receiptEmail;
  final Map<String, int> categoryQuantities;
  final Map<String, double> categoryCharges;
  final String? assignedTo;
  final String? assignedToEmail;
  final String? createdBy;
  final DateTime createdAt;
  final DateTime? completedAt;

  VettingRequestModel({
    required this.id,
    this.leadId,
    this.taskId,
    required this.status,
    this.clientName,
    this.clientPhone,
    this.siteAddress,
    this.availabilityDate,
    this.availabilityFrom,
    this.availabilityTill,
    this.vettingCharges,
    this.vettingNote,
    this.grossAmount,
    this.discountAmount,
    this.netPayable,
    this.receiptNumber,
    this.receiptEmail,
    this.categoryQuantities = const {},
    this.categoryCharges = const {},
    this.assignedTo,
    this.assignedToEmail,
    this.createdBy,
    required this.createdAt,
    this.completedAt,
  });

  factory VettingRequestModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return VettingRequestModel(
      id: doc.id,
      leadId: data['leadId'],
      taskId: data['taskId'],
      status: data['status'] ?? 'Pending',
      clientName: data['clientName'],
      clientPhone: data['clientPhone'],
      siteAddress: data['siteAddress'],
      availabilityDate: (data['availabilityDate'] as Timestamp?)?.toDate(),
      availabilityFrom: data['availabilityFrom'],
      availabilityTill: data['availabilityTill'],
      vettingCharges: (data['vettingCharges'] as num?)?.toDouble(),
      vettingNote: data['vettingNote'],
      grossAmount: (data['grossAmount'] as num?)?.toDouble(),
      discountAmount: (data['discountAmount'] as num?)?.toDouble(),
      netPayable: (data['netPayable'] as num?)?.toDouble(),
      receiptNumber: data['receiptNumber'],
      receiptEmail: data['receiptEmail'],
      categoryQuantities:
          (data['categoryQuantities'] as Map<String, dynamic>? ?? const {}).map(
            (k, v) => MapEntry(k, (v as num?)?.toInt() ?? 0),
          ),
      categoryCharges:
          (data['categoryCharges'] as Map<String, dynamic>? ?? const {}).map(
            (k, v) => MapEntry(k, (v as num?)?.toDouble() ?? 0),
          ),
      assignedTo: data['assignedTo'],
      assignedToEmail: data['assignedToEmail'],
      createdBy: data['createdBy'],
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      completedAt: (data['completedAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'leadId': leadId,
      'taskId': taskId,
      'status': status,
      'clientName': clientName,
      'clientPhone': clientPhone,
      'siteAddress': siteAddress,
      'availabilityDate': availabilityDate != null
          ? Timestamp.fromDate(availabilityDate!)
          : null,
      'availabilityFrom': availabilityFrom,
      'availabilityTill': availabilityTill,
      'vettingCharges': vettingCharges,
      'vettingNote': vettingNote,
      'grossAmount': grossAmount,
      'discountAmount': discountAmount,
      'netPayable': netPayable,
      'receiptNumber': receiptNumber,
      'receiptEmail': receiptEmail,
      'categoryQuantities': categoryQuantities,
      'categoryCharges': categoryCharges,
      'assignedTo': assignedTo,
      'assignedToEmail': assignedToEmail,
      'createdBy': createdBy,
      'createdAt': Timestamp.fromDate(createdAt),
      'completedAt': completedAt != null
          ? Timestamp.fromDate(completedAt!)
          : null,
    };
  }
}
