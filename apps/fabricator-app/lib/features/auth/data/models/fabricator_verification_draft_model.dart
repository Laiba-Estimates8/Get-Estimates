import 'package:app/features/auth/domain/entities/fabricator_verification_draft.dart';

class FabricatorVerificationDraftModel {
  const FabricatorVerificationDraftModel({
    required this.companyName,
    required this.companyPersonName,
    required this.ntnNumber,
    required this.workCategoryCode,
    required this.contactPersonName,
    required this.contactPersonMobileNumber,
    required this.businessLocation,
    required this.licenseFilePath,
    required this.licenseFileName,
    required this.registrationDocuments,
  });

  factory FabricatorVerificationDraftModel.fromEntity(
    FabricatorVerificationDraft draft,
  ) {
    return FabricatorVerificationDraftModel(
      companyName: draft.companyName,
      companyPersonName: draft.companyPersonName,
      ntnNumber: draft.ntnNumber,
      workCategoryCode: draft.workCategoryCode,
      contactPersonName: draft.contactPersonName,
      contactPersonMobileNumber: draft.contactPersonMobileNumber,
      businessLocation: draft.businessLocation,
      licenseFilePath: draft.licenseFilePath,
      licenseFileName: draft.licenseFileName,
      registrationDocuments: draft.registrationDocuments
          .map(FabricatorVerificationDraftDocumentModel.fromEntity)
          .toList(growable: false),
    );
  }

  factory FabricatorVerificationDraftModel.fromJson(Map<String, dynamic> json) {
    return FabricatorVerificationDraftModel(
      companyName: (json['companyName'] as String?) ?? '',
      companyPersonName: (json['companyPersonName'] as String?) ?? '',
      ntnNumber: (json['ntnNumber'] as String?) ?? '',
      workCategoryCode:
          (json['workCategoryCode'] as String?) ??
          (json['fabricatedWorkCategoryCode'] as String?) ??
          '',
      contactPersonName: (json['contactPersonName'] as String?) ?? '',
      contactPersonMobileNumber:
          (json['contactPersonMobileNumber'] as String?) ?? '',
      businessLocation: (json['businessLocation'] as String?) ?? '',
      licenseFilePath: (json['licenseFilePath'] as String?) ?? '',
      licenseFileName: (json['licenseFileName'] as String?) ?? '',
      registrationDocuments:
          ((json['registrationDocuments'] as List?) ?? const <dynamic>[])
              .whereType<Map>()
              .map(
                (raw) => FabricatorVerificationDraftDocumentModel.fromJson(
                  raw.cast<String, dynamic>(),
                ),
              )
              .where((document) => document.filePath.trim().isNotEmpty)
              .toList(growable: false),
    );
  }

  final String companyName;
  final String companyPersonName;
  final String ntnNumber;
  final String workCategoryCode;
  final String contactPersonName;
  final String contactPersonMobileNumber;
  final String businessLocation;
  final String licenseFilePath;
  final String licenseFileName;
  final List<FabricatorVerificationDraftDocumentModel> registrationDocuments;

  FabricatorVerificationDraft toEntity() {
    final restoredDocuments = registrationDocuments
        .map((document) => document.toEntity())
        .toList(growable: false);
    return FabricatorVerificationDraft(
      companyName: companyName,
      companyPersonName: companyPersonName,
      ntnNumber: ntnNumber,
      workCategoryCode: workCategoryCode,
      contactPersonName: contactPersonName,
      contactPersonMobileNumber: contactPersonMobileNumber,
      businessLocation: businessLocation,
      licenseFilePath: licenseFilePath,
      licenseFileName: licenseFileName,
      registrationDocuments: restoredDocuments.isNotEmpty
          ? restoredDocuments
          : [
              if (licenseFilePath.trim().isNotEmpty &&
                  licenseFileName.trim().isNotEmpty)
                FabricatorVerificationDraftDocument(
                  filePath: licenseFilePath,
                  fileName: licenseFileName,
                  byteLength: 0,
                ),
            ],
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'companyName': companyName,
      'companyPersonName': companyPersonName,
      'ntnNumber': ntnNumber,
      'workCategoryCode': workCategoryCode,
      'contactPersonName': contactPersonName,
      'contactPersonMobileNumber': contactPersonMobileNumber,
      'businessLocation': businessLocation,
      'licenseFilePath': licenseFilePath,
      'licenseFileName': licenseFileName,
      'registrationDocuments': registrationDocuments
          .map((document) => document.toJson())
          .toList(growable: false),
    };
  }
}

class FabricatorVerificationDraftDocumentModel {
  const FabricatorVerificationDraftDocumentModel({
    required this.filePath,
    required this.fileName,
    required this.byteLength,
  });

  factory FabricatorVerificationDraftDocumentModel.fromEntity(
    FabricatorVerificationDraftDocument document,
  ) {
    return FabricatorVerificationDraftDocumentModel(
      filePath: document.filePath,
      fileName: document.fileName,
      byteLength: document.byteLength,
    );
  }

  factory FabricatorVerificationDraftDocumentModel.fromJson(
    Map<String, dynamic> json,
  ) {
    return FabricatorVerificationDraftDocumentModel(
      filePath: (json['filePath'] as String?) ?? '',
      fileName: (json['fileName'] as String?) ?? '',
      byteLength: (json['byteLength'] as num?)?.toInt() ?? 0,
    );
  }

  final String filePath;
  final String fileName;
  final int byteLength;

  FabricatorVerificationDraftDocument toEntity() {
    return FabricatorVerificationDraftDocument(
      filePath: filePath,
      fileName: fileName,
      byteLength: byteLength,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'filePath': filePath,
      'fileName': fileName,
      'byteLength': byteLength,
    };
  }
}
