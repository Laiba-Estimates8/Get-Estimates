import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/fabricator_verification_record.dart';

class FabricatorVerificationRecordModel {
  const FabricatorVerificationRecordModel({
    required this.uid,
    required this.role,
    required this.accountStatus,
    required this.verificationStatus,
    required this.businessName,
    required this.ownerName,
    required this.phone,
    required this.ntnNumber,
    required this.workCategoryCode,
    required this.kycStatus,
    required this.licenseUrl,
    required this.licensePath,
    required this.submittedAt,
    required this.reviewedAt,
    required this.reviewerUid,
    required this.reviewerName,
    required this.businessAddress,
    required this.contactPersonName,
    required this.contactPersonMobileNumber,
    required this.legalDocumentUrls,
    required this.registrationDocuments,
    required this.source,
  });

  final String uid;
  final String role;
  final String accountStatus;
  final String verificationStatus;
  final String businessName;
  final String ownerName;
  final String phone;
  final String ntnNumber;
  final String workCategoryCode;
  final String kycStatus;
  final String licenseUrl;
  final String licensePath;
  final DateTime? submittedAt;
  final DateTime? reviewedAt;
  final String reviewerUid;
  final String reviewerName;
  final String businessAddress;
  final String contactPersonName;
  final String contactPersonMobileNumber;
  final List<String> legalDocumentUrls;
  final List<FabricatorRegistrationDocument> registrationDocuments;
  final String source;

  FabricatorVerificationRecord toEntity() {
    return FabricatorVerificationRecord(
      uid: uid,
      role: role,
      accountStatus: accountStatus,
      verificationStatus: verificationStatus,
      businessName: businessName,
      ownerName: ownerName,
      phone: phone,
      ntnNumber: ntnNumber,
      workCategoryCode: workCategoryCode,
      kycStatus: kycStatus,
      licenseUrl: licenseUrl,
      licensePath: licensePath,
      submittedAt: submittedAt,
      reviewedAt: reviewedAt,
      reviewerUid: reviewerUid,
      reviewerName: reviewerName,
      businessAddress: businessAddress,
      contactPersonName: contactPersonName,
      contactPersonMobileNumber: contactPersonMobileNumber,
      legalDocumentUrls: legalDocumentUrls,
      registrationDocuments: registrationDocuments,
      source: source,
    );
  }

  factory FabricatorVerificationRecordModel.fromDocuments({
    required String uid,
    required Map<String, dynamic> userData,
    required Map<String, dynamic> fabricatorData,
    required Map<String, dynamic> verificationData,
  }) {
    String normalizedVerificationStatus() {
      final fromUser = (userData['verificationStatus'] as String? ?? '')
          .trim()
          .toLowerCase();
      if (fromUser.isNotEmpty) return fromUser;
      final fromVerification =
          (verificationData['verificationStatus'] as String? ??
                  verificationData['status'] as String? ??
                  '')
              .trim()
              .toLowerCase();
      if (fromVerification.isNotEmpty) return fromVerification;
      final fromFabricator = (fabricatorData['kycStatus'] as String? ?? '')
          .trim()
          .toLowerCase();
      if (fromFabricator.contains('approved')) return 'approved';
      if (fromFabricator.contains('rejected')) return 'rejected';
      if (fromFabricator.contains('pending')) return 'pending';
      return 'pending';
    }

    String normalizedKycStatus(String verificationStatus) {
      final raw = (fabricatorData['kycStatus'] as String? ?? '').trim();
      if (raw.isNotEmpty) return raw;
      switch (verificationStatus) {
        case 'approved':
          return 'Approved';
        case 'rejected':
          return 'Rejected';
        default:
          return 'Pending';
      }
    }

    String mapLegacyFabricatorTypeToCategory(String value) {
      switch (value.trim().toLowerCase()) {
        case 'aluminum_upvc':
          return 'FWC-1';
        case 'iron_steel':
          return 'FWC-2';
        case 'wood':
          return 'FWC-3';
        case 'ceilings':
          return 'FWC-4';
        default:
          return value.trim();
      }
    }

    DateTime? asDate(dynamic value) {
      if (value is Timestamp) return value.toDate();
      return null;
    }

    String firstString(List<dynamic> values) {
      for (final value in values) {
        final text = (value as String? ?? '').trim();
        if (text.isNotEmpty) return text;
      }
      return '';
    }

    final verificationStatus = normalizedVerificationStatus();
    final legacyType =
        (userData['fabricatorType'] ??
                verificationData['fabricatorType'] ??
                fabricatorData['fabricatorType'] ??
                '')
            .toString();
    final workCategoryCode = firstString([
      userData['workCategoryCode'],
      verificationData['workCategoryCode'],
      fabricatorData['workCategoryCode'],
      userData['fabricatedWorkCategoryCode'],
      verificationData['fabricatedWorkCategoryCode'],
      fabricatorData['fabricatedWorkCategoryCode'],
      mapLegacyFabricatorTypeToCategory(legacyType),
    ]);

    final legalDocumentUrls =
        (fabricatorData['legalDocumentUrls'] as List<dynamic>?)
            ?.map((item) => item.toString())
            .where((item) => item.trim().isNotEmpty)
            .toList() ??
        const <String>[];
    final registrationDocuments =
        ((verificationData['registrationDocuments'] as List<dynamic>?) ??
                const <dynamic>[])
            .whereType<Map>()
            .map((raw) {
              final data = Map<String, dynamic>.from(raw);
              return FabricatorRegistrationDocument(
                storagePath: firstString([data['storagePath']]),
                fileName: firstString([data['fileName'], data['filename']]),
                mimeType: firstString([data['mimeType'], data['contentType']]),
                sizeBytes: (data['sizeBytes'] as num?)?.toInt() ?? 0,
              );
            })
            .where((document) => document.storagePath.isNotEmpty)
            .toList(growable: false);

    final licenseUrl = firstString([
      verificationData['licenseUrl'],
      (verificationData['licenseMetadata'] as Map<String, dynamic>?)?['url'],
      legalDocumentUrls.isNotEmpty ? legalDocumentUrls.first : '',
    ]);

    final source = firstString([
      verificationData['source'],
      fabricatorData['source'],
      userData['source'],
    ]);

    return FabricatorVerificationRecordModel(
      uid: uid,
      role: firstString([userData['role'], 'fabricator']),
      accountStatus: firstString([userData['accountStatus']]),
      verificationStatus: verificationStatus,
      businessName: firstString([
        fabricatorData['businessName'],
        fabricatorData['companyName'],
        verificationData['companyName'],
      ]),
      ownerName: firstString([
        fabricatorData['ownerName'],
        fabricatorData['companyPersonName'],
        verificationData['companyPersonName'],
        fabricatorData['contactPersonName'],
        verificationData['contactPersonName'],
      ]),
      phone: firstString([
        fabricatorData['phone'],
        verificationData['contactPersonMobileNumber'],
        fabricatorData['contactPersonMobileNumber'],
        userData['phoneNumber'],
        userData['phone'],
      ]),
      ntnNumber: firstString([
        verificationData['ntnNumber'],
        fabricatorData['ntnNumber'],
      ]),
      workCategoryCode: workCategoryCode,
      kycStatus: normalizedKycStatus(verificationStatus),
      licenseUrl: licenseUrl,
      licensePath: firstString([
        verificationData['licenseStoragePath'],
        (verificationData['licenseMetadata']
            as Map<String, dynamic>?)?['storagePath'],
      ]),
      submittedAt: asDate(
        verificationData['createdAt'] ?? fabricatorData['createdAt'],
      ),
      reviewedAt: asDate(
        verificationData['reviewedAt'] ?? fabricatorData['verifiedAt'],
      ),
      reviewerUid: firstString([verificationData['reviewedByUid']]),
      reviewerName: firstString([verificationData['reviewedByName']]),
      businessAddress: firstString([
        fabricatorData['businessAddress'],
        fabricatorData['businessLocation'],
        verificationData['businessLocation'],
      ]),
      contactPersonName: firstString([
        verificationData['contactPersonName'],
        fabricatorData['contactPersonName'],
      ]),
      contactPersonMobileNumber: firstString([
        verificationData['contactPersonMobileNumber'],
        fabricatorData['contactPersonMobileNumber'],
      ]),
      legalDocumentUrls: legalDocumentUrls,
      registrationDocuments: registrationDocuments,
      source: source,
    );
  }
}
