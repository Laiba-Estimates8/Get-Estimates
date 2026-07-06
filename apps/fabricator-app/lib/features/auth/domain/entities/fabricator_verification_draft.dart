class FabricatorVerificationDraft {
  const FabricatorVerificationDraft({
    this.companyName = '',
    this.companyPersonName = '',
    this.ntnNumber = '',
    this.fabricatedWorkCategoryCode = '',
    this.contactPersonName = '',
    this.contactPersonMobileNumber = '',
    this.businessLocation = '',
    this.licenseFilePath = '',
    this.licenseFileName = '',
  });

  final String companyName;
  final String companyPersonName;
  final String ntnNumber;
  final String fabricatedWorkCategoryCode;
  final String contactPersonName;
  final String contactPersonMobileNumber;
  final String businessLocation;
  final String licenseFilePath;
  final String licenseFileName;

  bool get hasSelectedLicense =>
      licenseFilePath.trim().isNotEmpty && licenseFileName.trim().isNotEmpty;

  bool get isEmpty =>
      companyName.trim().isEmpty &&
      companyPersonName.trim().isEmpty &&
      ntnNumber.trim().isEmpty &&
      fabricatedWorkCategoryCode.trim().isEmpty &&
      contactPersonName.trim().isEmpty &&
      contactPersonMobileNumber.trim().isEmpty &&
      businessLocation.trim().isEmpty &&
      !hasSelectedLicense;

  FabricatorVerificationDraft copyWith({
    String? companyName,
    String? companyPersonName,
    String? ntnNumber,
    String? fabricatedWorkCategoryCode,
    String? contactPersonName,
    String? contactPersonMobileNumber,
    String? businessLocation,
    String? licenseFilePath,
    String? licenseFileName,
  }) {
    return FabricatorVerificationDraft(
      companyName: companyName ?? this.companyName,
      companyPersonName: companyPersonName ?? this.companyPersonName,
      ntnNumber: ntnNumber ?? this.ntnNumber,
      fabricatedWorkCategoryCode:
          fabricatedWorkCategoryCode ?? this.fabricatedWorkCategoryCode,
      contactPersonName: contactPersonName ?? this.contactPersonName,
      contactPersonMobileNumber:
          contactPersonMobileNumber ?? this.contactPersonMobileNumber,
      businessLocation: businessLocation ?? this.businessLocation,
      licenseFilePath: licenseFilePath ?? this.licenseFilePath,
      licenseFileName: licenseFileName ?? this.licenseFileName,
    );
  }
}
