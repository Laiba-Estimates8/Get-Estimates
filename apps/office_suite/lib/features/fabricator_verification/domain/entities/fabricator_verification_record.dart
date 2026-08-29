class FabricatorVerificationRecord {
  const FabricatorVerificationRecord({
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

  bool get isPending => const {
    'pending',
    'not_submitted',
    'verification_required',
    'verification_pending',
    'submitted',
    'verification_submitted',
  }.contains(verificationStatus);
  bool get isApproved => verificationStatus == 'approved';
  bool get isRejected => verificationStatus == 'rejected';

  String get displayVerificationStatus {
    switch (verificationStatus) {
      case 'approved':
        return 'Approved';
      case 'rejected':
        return 'Rejected';
      default:
        return 'Pending';
    }
  }

  String get displayAccountStatus {
    if (accountStatus.isEmpty) return 'Unknown';
    return accountStatus
        .split('_')
        .where((part) => part.isNotEmpty)
        .map((part) => '${part[0].toUpperCase()}${part.substring(1)}')
        .join(' ');
  }

  String get displayWorkCategory {
    switch (workCategoryCode.trim().toUpperCase()) {
      case 'FWC-1':
        return 'Aluminum, uPVC & Glass';
      case 'FWC-2':
        return 'Steel & Iron';
      case 'FWC-3':
        return 'Wood';
      case 'FWC-4':
        return 'Ceilings';
      default:
        return workCategoryCode;
    }
  }
}

class FabricatorRegistrationDocument {
  const FabricatorRegistrationDocument({
    required this.storagePath,
    required this.fileName,
    required this.mimeType,
    required this.sizeBytes,
  });

  final String storagePath;
  final String fileName;
  final String mimeType;
  final int sizeBytes;

  bool get isImage => mimeType.toLowerCase().startsWith('image/');
}
