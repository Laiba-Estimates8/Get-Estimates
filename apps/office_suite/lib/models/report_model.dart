import 'package:cloud_firestore/cloud_firestore.dart';

class ReportModel {
  final String id;
  final String vettingRequestId;
  final Map<String, dynamic>? measurements;
  final String? notes;
  final String? pdfUrl;
  final String? createdBy;
  final DateTime createdAt;

  ReportModel({
    required this.id,
    required this.vettingRequestId,
    this.measurements,
    this.notes,
    this.pdfUrl,
    this.createdBy,
    required this.createdAt,
  });

  factory ReportModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ReportModel(
      id: doc.id,
      vettingRequestId: data['vettingRequestId'] ?? '',
      measurements: data['measurements'] as Map<String, dynamic>?,
      notes: data['notes'],
      pdfUrl: data['pdfUrl'],
      createdBy: data['createdBy'],
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'vettingRequestId': vettingRequestId,
      'measurements': measurements,
      'notes': notes,
      'pdfUrl': pdfUrl,
      'createdBy': createdBy,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}
