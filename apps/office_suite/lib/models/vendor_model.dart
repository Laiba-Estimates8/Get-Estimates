import 'package:cloud_firestore/cloud_firestore.dart';

/// KYC lifecycle states for a Fabricator.
abstract class FabricatorKycStatus {
  static const pending  = 'Pending';
  static const approved = 'Approved';
  static const rejected = 'Rejected';
  static const all = [pending, approved, rejected];
}

/// Project status values under a Fabricator.
abstract class FabricatorProjectStatus {
  static const pending   = 'Pending';
  static const active    = 'Active';
  static const completed = 'Completed';
  static const rejected  = 'Rejected';
  static const all = [pending, active, completed, rejected];
}

// ─── FabricatorModel ─────────────────────────────────────────────────────────

class FabricatorModel {
  final String id;
  final String businessName;
  final String? ownerName;

  // Contact
  final String? phone;
  final String? email;
  final String? whatsapp;

  // Address
  final String? businessAddress;

  // Legal & financial
  final List<String> legalDocumentUrls;
  final double? agreedSharePercent;   // e.g. 15.0 = 15 %

  // KYC
  final String kycStatus;             // FabricatorKycStatus constant
  final DateTime? verifiedAt;
  final String? notes;

  final DateTime createdAt;
  final DateTime updatedAt;

  const FabricatorModel({
    required this.id,
    required this.businessName,
    this.ownerName,
    this.phone,
    this.email,
    this.whatsapp,
    this.businessAddress,
    this.legalDocumentUrls = const [],
    this.agreedSharePercent,
    this.kycStatus = FabricatorKycStatus.pending,
    this.verifiedAt,
    this.notes,
    required this.createdAt,
    required this.updatedAt,
  });

  factory FabricatorModel.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return FabricatorModel(
      id:                  doc.id,
      businessName:        d['businessName']        as String? ?? '',
      ownerName:           d['ownerName']           as String?,
      phone:               d['phone']               as String?,
      email:               d['email']               as String?,
      whatsapp:            d['whatsapp']            as String?,
      businessAddress:     d['businessAddress']     as String?,
      legalDocumentUrls:
          (d['legalDocumentUrls'] as List<dynamic>?)?.cast<String>() ?? [],
      agreedSharePercent:
          (d['agreedSharePercent'] as num?)?.toDouble(),
      kycStatus:           d['kycStatus']           as String?
          ?? FabricatorKycStatus.pending,
      verifiedAt:          (d['verifiedAt'] as Timestamp?)?.toDate(),
      notes:               d['notes']               as String?,
      createdAt:
          (d['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt:
          (d['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() => {
        'businessName':        businessName,
        'ownerName':           ownerName,
        'phone':               phone,
        'email':               email,
        'whatsapp':            whatsapp,
        'businessAddress':     businessAddress,
        'legalDocumentUrls':   legalDocumentUrls,
        'agreedSharePercent':  agreedSharePercent,
        'kycStatus':           kycStatus,
        'verifiedAt':
            verifiedAt != null ? Timestamp.fromDate(verifiedAt!) : null,
        'notes':               notes,
        'createdAt':           Timestamp.fromDate(createdAt),
        'updatedAt':           Timestamp.fromDate(updatedAt),
      };

  FabricatorModel copyWith({
    String? businessName,
    String? ownerName,
    String? phone,
    String? email,
    String? whatsapp,
    String? businessAddress,
    List<String>? legalDocumentUrls,
    double? agreedSharePercent,
    String? kycStatus,
    DateTime? verifiedAt,
    String? notes,
  }) =>
      FabricatorModel(
        id:                  id,
        businessName:        businessName        ?? this.businessName,
        ownerName:           ownerName           ?? this.ownerName,
        phone:               phone               ?? this.phone,
        email:               email               ?? this.email,
        whatsapp:            whatsapp            ?? this.whatsapp,
        businessAddress:     businessAddress     ?? this.businessAddress,
        legalDocumentUrls:   legalDocumentUrls   ?? this.legalDocumentUrls,
        agreedSharePercent:  agreedSharePercent  ?? this.agreedSharePercent,
        kycStatus:           kycStatus           ?? this.kycStatus,
        verifiedAt:          verifiedAt          ?? this.verifiedAt,
        notes:               notes               ?? this.notes,
        createdAt:           createdAt,
        updatedAt:           DateTime.now(),
      );
}

// ─── FabricatorProjectModel ───────────────────────────────────────────────────

class FabricatorProjectModel {
  final String id;
  final String fabricatorId;
  final String projectTitle;
  final String? clientName;
  final String status;   // FabricatorProjectStatus constant
  final double amount;   // PKR
  final String? bidId;   // optional reference to approved bid
  final DateTime createdAt;
  final DateTime updatedAt;

  const FabricatorProjectModel({
    required this.id,
    required this.fabricatorId,
    required this.projectTitle,
    this.clientName,
    required this.status,
    required this.amount,
    this.bidId,
    required this.createdAt,
    required this.updatedAt,
  });

  factory FabricatorProjectModel.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return FabricatorProjectModel(
      id:            doc.id,
      fabricatorId:  d['fabricatorId']  as String? ?? '',
      projectTitle:  d['projectTitle']  as String? ?? '',
      clientName:    d['clientName']    as String?,
      status:        d['status']        as String?
          ?? FabricatorProjectStatus.pending,
      amount:        (d['amount'] as num?)?.toDouble() ?? 0,
      bidId:         d['bidId']         as String?,
      createdAt:
          (d['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt:
          (d['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() => {
        'fabricatorId': fabricatorId,
        'projectTitle': projectTitle,
        'clientName':   clientName,
        'status':       status,
        'amount':       amount,
        'bidId':        bidId,
        'createdAt':    Timestamp.fromDate(createdAt),
        'updatedAt':    Timestamp.fromDate(updatedAt),
      };
}
