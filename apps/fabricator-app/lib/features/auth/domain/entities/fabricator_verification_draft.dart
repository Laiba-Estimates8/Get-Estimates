class FabricatorVerificationDraft {
  const FabricatorVerificationDraft({
    this.companyName = '',
    this.companyPersonName = '',
    this.ntnNumber = '',
    this.workCategoryCode = '',
    this.contactPersonName = '',
    this.contactPersonMobileNumber = '',
    this.businessLocation = '',
    this.licenseFilePath = '',
    this.licenseFileName = '',
    this.registrationDocuments = const <FabricatorVerificationDraftDocument>[],
  });

  final String companyName;
  final String companyPersonName;
  final String ntnNumber;
  final String workCategoryCode;
  final String contactPersonName;
  final String contactPersonMobileNumber;
  final String businessLocation;
  final String licenseFilePath;
  final String licenseFileName;
  final List<FabricatorVerificationDraftDocument> registrationDocuments;

  bool get hasSelectedLicense =>
      registrationDocuments.isNotEmpty ||
      (licenseFilePath.trim().isNotEmpty && licenseFileName.trim().isNotEmpty);

  bool get isEmpty =>
      companyName.trim().isEmpty &&
      companyPersonName.trim().isEmpty &&
      ntnNumber.trim().isEmpty &&
      workCategoryCode.trim().isEmpty &&
      contactPersonName.trim().isEmpty &&
      contactPersonMobileNumber.trim().isEmpty &&
      businessLocation.trim().isEmpty &&
      !hasSelectedLicense;

  FabricatorVerificationDraft copyWith({
    String? companyName,
    String? companyPersonName,
    String? ntnNumber,
    String? workCategoryCode,
    String? contactPersonName,
    String? contactPersonMobileNumber,
    String? businessLocation,
    String? licenseFilePath,
    String? licenseFileName,
    List<FabricatorVerificationDraftDocument>? registrationDocuments,
  }) {
    return FabricatorVerificationDraft(
      companyName: companyName ?? this.companyName,
      companyPersonName: companyPersonName ?? this.companyPersonName,
      ntnNumber: ntnNumber ?? this.ntnNumber,
      workCategoryCode: workCategoryCode ?? this.workCategoryCode,
      contactPersonName: contactPersonName ?? this.contactPersonName,
      contactPersonMobileNumber:
          contactPersonMobileNumber ?? this.contactPersonMobileNumber,
      businessLocation: businessLocation ?? this.businessLocation,
      licenseFilePath: licenseFilePath ?? this.licenseFilePath,
      licenseFileName: licenseFileName ?? this.licenseFileName,
      registrationDocuments:
          registrationDocuments ?? this.registrationDocuments,
    );
  }
}

class FabricatorVerificationDraftDocument {
  const FabricatorVerificationDraftDocument({
    required this.filePath,
    required this.fileName,
    required this.byteLength,
  });

  final String filePath;
  final String fileName;
  final int byteLength;
}
