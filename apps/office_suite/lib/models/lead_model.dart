import 'package:cloud_firestore/cloud_firestore.dart';

/// Lead statuses — must match Firestore `status` values exactly.
abstract class LeadStatus {
  static const newLead    = 'New';
  static const assigned   = 'Assigned';
  static const inProgress = 'In Progress';
  static const visitComplete = 'Visit Complete';
  static const quotationSent = 'Quotation Sent';
  static const orderGenerated = 'Order Generated';
  static const junkLead = 'Junk Lead';

  static const all = [
    newLead,
    assigned,
    inProgress,
    visitComplete,
    quotationSent,
    orderGenerated,
    junkLead,
  ];
}

abstract class LeadSource {
  static const socialMedia = 'Social media';
  static const personalRelation = 'Personal Relation';
  static const fieldSalesExecutive = 'Field Sales Executive';
  static const referral = 'Refferal';

  static const all = [
    socialMedia,
    personalRelation,
    fieldSalesExecutive,
    referral,
  ];
}

class LeadModel {
  final String id;
  final String customerName;
  final String phone;
  final String address;
  final double? latitude;
  final double? longitude;
  final String status;
  final String? assignedTo;
  final String? createdBy;
  final DateTime createdAt;

  // New structured fields
  final String? plotNo;
  final String? block;
  final String? sector;
  final String? area;
  final String? schemeName;
  final DateTime? applyDate;
  final String? leadSource;

  const LeadModel({
    required this.id,
    required this.customerName,
    required this.phone,
    required this.address,
    this.latitude,
    this.longitude,
    required this.status,
    this.assignedTo,
    this.createdBy,
    required this.createdAt,
    this.plotNo,
    this.block,
    this.sector,
    this.area,
    this.schemeName,
    this.applyDate,
    this.leadSource,
  });

  GeoPoint? get geoPoint => (latitude != null && longitude != null)
      ? GeoPoint(latitude!, longitude!)
      : null;

  bool get hasLocation => latitude != null && longitude != null;

  /// Build a readable address string from structured fields.
  String get fullAddress {
    final parts = <String>[];
    if (plotNo != null && plotNo!.isNotEmpty) parts.add('Plot $plotNo');
    if (block != null && block!.isNotEmpty) parts.add('Block $block');
    if (sector != null && sector!.isNotEmpty) parts.add('Sector $sector');
    if (area != null && area!.isNotEmpty) parts.add(area!);
    if (schemeName != null && schemeName!.isNotEmpty) parts.add(schemeName!);
    if (parts.isNotEmpty) return parts.join(', ');
    return address;
  }

  factory LeadModel.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return LeadModel(
      id: doc.id,
      customerName: d['customerName'] as String? ?? '',
      phone: d['phone'] as String? ?? '',
      address: d['address'] as String? ?? '',
      latitude: (d['latitude'] as num?)?.toDouble(),
      longitude: (d['longitude'] as num?)?.toDouble(),
      status: d['status'] as String? ?? LeadStatus.newLead,
      assignedTo: d['assignedTo'] as String?,
      createdBy: d['createdBy'] as String?,
      createdAt:
          (d['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      plotNo: d['plotNo'] as String?,
      block: d['block'] as String?,
      sector: d['sector'] as String?,
      area: d['area'] as String?,
      schemeName: d['schemeName'] as String?,
      applyDate: (d['applyDate'] as Timestamp?)?.toDate(),
      leadSource: d['leadSource'] as String?,
    );
  }

  Map<String, dynamic> toFirestore() => {
        'customerName': customerName,
        'phone': phone,
        'address': address,
        'latitude': latitude,
        'longitude': longitude,
        'status': status,
        'assignedTo': assignedTo,
        'createdBy': createdBy,
        'createdAt': Timestamp.fromDate(createdAt),
        'plotNo': plotNo,
        'block': block,
        'sector': sector,
        'area': area,
        'schemeName': schemeName,
        if (applyDate != null) 'applyDate': Timestamp.fromDate(applyDate!),
        'leadSource': leadSource,
      };

  LeadModel copyWith({
    String? customerName,
    String? phone,
    String? address,
    double? latitude,
    double? longitude,
    String? status,
    String? assignedTo,
    String? createdBy,
    String? plotNo,
    String? block,
    String? sector,
    String? area,
    String? schemeName,
    DateTime? applyDate,
    String? leadSource,
  }) =>
      LeadModel(
        id: id,
        customerName: customerName ?? this.customerName,
        phone: phone ?? this.phone,
        address: address ?? this.address,
        latitude: latitude ?? this.latitude,
        longitude: longitude ?? this.longitude,
        status: status ?? this.status,
        assignedTo: assignedTo ?? this.assignedTo,
        createdBy: createdBy ?? this.createdBy,
        createdAt: createdAt,
        plotNo: plotNo ?? this.plotNo,
        block: block ?? this.block,
        sector: sector ?? this.sector,
        area: area ?? this.area,
        schemeName: schemeName ?? this.schemeName,
        applyDate: applyDate ?? this.applyDate,
        leadSource: leadSource ?? this.leadSource,
      );
}
