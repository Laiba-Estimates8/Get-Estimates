import 'dart:convert';

import 'package:app/features/auth/domain/entities/professional_access.dart';

class ProfessionalAccessModel {
  const ProfessionalAccessModel({
    required this.uid,
    required this.isAuthenticated,
    required this.hasDesignerRole,
    required this.fullName,
    required this.city,
    required this.verificationStatus,
  });

  final String uid;
  final bool isAuthenticated;
  final bool hasDesignerRole;
  final String fullName;
  final String city;
  final ProfessionalVerificationStatus verificationStatus;

  ProfessionalAccessSnapshot toEntity() => ProfessionalAccessSnapshot(
    uid: uid,
    isAuthenticated: isAuthenticated,
    hasDesignerRole: hasDesignerRole,
    fullName: fullName,
    city: city,
    verificationStatus: verificationStatus,
  );

  String toJson() => jsonEncode(<String, Object?>{
    'uid': uid,
    'isAuthenticated': isAuthenticated,
    'hasDesignerRole': hasDesignerRole,
    'fullName': fullName,
    'city': city,
    'verificationStatus': verificationStatus.name,
  });

  factory ProfessionalAccessModel.fromJson(String source) {
    final json = jsonDecode(source) as Map<String, dynamic>;
    final statusName = json['verificationStatus']?.toString() ?? '';
    return ProfessionalAccessModel(
      uid: json['uid']?.toString() ?? '',
      isAuthenticated: json['isAuthenticated'] == true,
      hasDesignerRole: json['hasDesignerRole'] == true,
      fullName: json['fullName']?.toString() ?? '',
      city: json['city']?.toString() ?? '',
      verificationStatus: ProfessionalVerificationStatus.values.firstWhere(
        (value) => value.name == statusName,
        orElse: () => ProfessionalVerificationStatus.notSubmitted,
      ),
    );
  }
}
