import 'package:app/features/auth/domain/entities/fabricator_verification_draft.dart';

class FabricatorVerificationDraftModel {
  const FabricatorVerificationDraftModel({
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

  factory FabricatorVerificationDraftModel.fromEntity(
    FabricatorVerificationDraft draft,
  ) {
    return FabricatorVerificationDraftModel(
      companyName: draft.companyName,
      companyPersonName: draft.companyPersonName,
      ntnNumber: draft.ntnNumber,
      fabricatedWorkCategoryCode: draft.fabricatedWorkCategoryCode,
      contactPersonName: draft.contactPersonName,
      contactPersonMobileNumber: draft.contactPersonMobileNumber,
      businessLocation: draft.businessLocation,
      licenseFilePath: draft.licenseFilePath,
      licenseFileName: draft.licenseFileName,
    );
  }

  factory FabricatorVerificationDraftModel.fromJson(
    Map<String, dynamic> json,
  ) {
    return FabricatorVerificationDraftModel(
      companyName: (json['companyName'] as String?) ?? '',
      companyPersonName: (json['companyPersonName'] as String?) ?? '',
      ntnNumber: (json['ntnNumber'] as String?) ?? '',
      fabricatedWorkCategoryCode:
          (json['fabricatedWorkCategoryCode'] as String?) ?? '',
      contactPersonName: (json['contactPersonName'] as String?) ?? '',
      contactPersonMobileNumber:
          (json['contactPersonMobileNumber'] as String?) ?? '',
      businessLocation: (json['businessLocation'] as String?) ?? '',
      licenseFilePath: (json['licenseFilePath'] as String?) ?? '',
      licenseFileName: (json['licenseFileName'] as String?) ?? '',
    );
  }

  final String companyName;
  final String companyPersonName;
  final String ntnNumber;
  final String fabricatedWorkCategoryCode;
  final String contactPersonName;
  final String contactPersonMobileNumber;
  final String businessLocation;
  final String licenseFilePath;
  final String licenseFileName;

  FabricatorVerificationDraft toEntity() {
    return FabricatorVerificationDraft(
      companyName: companyName,
      companyPersonName: companyPersonName,
      ntnNumber: ntnNumber,
      fabricatedWorkCategoryCode: fabricatedWorkCategoryCode,
      contactPersonName: contactPersonName,
      contactPersonMobileNumber: contactPersonMobileNumber,
      businessLocation: businessLocation,
      licenseFilePath: licenseFilePath,
      licenseFileName: licenseFileName,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'companyName': companyName,
      'companyPersonName': companyPersonName,
      'ntnNumber': ntnNumber,
      'fabricatedWorkCategoryCode': fabricatedWorkCategoryCode,
      'contactPersonName': contactPersonName,
      'contactPersonMobileNumber': contactPersonMobileNumber,
      'businessLocation': businessLocation,
      'licenseFilePath': licenseFilePath,
      'licenseFileName': licenseFileName,
    };
  }
}
