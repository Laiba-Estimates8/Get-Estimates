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
    required this.fabricatedWorkCategoryCode,
    required this.fabricatorType,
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
  final String fabricatedWorkCategoryCode;
  final String fabricatorType;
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
  final String source;

  bool get isPending => verificationStatus == 'pending';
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
}
