class FabricatorVerificationSubmission {
  const FabricatorVerificationSubmission({
    required this.companyName,
    required this.companyPersonName,
    required this.ntnNumber,
    required this.workCategoryCode,
    required this.contactPersonName,
    required this.contactPersonMobileNumber,
    required this.businessLocation,
    required this.licenseFilePath,
    required this.licenseFileName,
    this.registrationDocuments = const <SelectedRegistrationDocument>[],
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
  final List<SelectedRegistrationDocument> registrationDocuments;
}

class SelectedRegistrationDocument {
  const SelectedRegistrationDocument({
    required this.filePath,
    required this.fileName,
    required this.byteLength,
    required this.contentType,
  });

  final String filePath;
  final String fileName;
  final int byteLength;
  final String contentType;
}
