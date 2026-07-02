class FabricatorVerificationSubmission {
  const FabricatorVerificationSubmission({
    required this.companyName,
    required this.companyPersonName,
    required this.ntnNumber,
    required this.fabricatedWorkCategoryCode,
    required this.contactPersonName,
    required this.contactPersonMobileNumber,
    required this.businessLocation,
    required this.licenseFilePath,
    required this.licenseFileName,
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
}
