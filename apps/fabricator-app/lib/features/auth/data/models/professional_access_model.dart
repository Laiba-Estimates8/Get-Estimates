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
    this.availableRoles = const <ProfessionalRole>{},
    this.primaryRole,
    this.source = ProfessionalAccessSource.remote,
  });

  final String uid;
  final bool isAuthenticated;
  final bool hasDesignerRole;
  final String fullName;
  final String city;
  final ProfessionalVerificationStatus verificationStatus;
  final Set<ProfessionalRole> availableRoles;
  final ProfessionalRole? primaryRole;
  final ProfessionalAccessSource source;

  ProfessionalAccessSnapshot toEntity() => ProfessionalAccessSnapshot(
    uid: uid,
    isAuthenticated: isAuthenticated,
    hasDesignerRole: hasDesignerRole,
    fullName: fullName,
    city: city,
    verificationStatus: verificationStatus,
    availableRoles: availableRoles,
    primaryRole: primaryRole,
    source: source,
  );

  String toJson() => jsonEncode(<String, Object?>{
    'uid': uid,
    'isAuthenticated': isAuthenticated,
    'hasDesignerRole': hasDesignerRole,
    'fullName': fullName,
    'city': city,
    'verificationStatus': verificationStatus.name,
    'availableRoles': availableRoles.map((role) => role.backendKey).toList(),
    'primaryRole': primaryRole?.backendKey,
    'source': source.name,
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
      availableRoles: (json['availableRoles'] as List? ?? const <Object>[])
          .map(ProfessionalRole.fromBackend)
          .whereType<ProfessionalRole>()
          .toSet(),
      primaryRole: ProfessionalRole.fromBackend(json['primaryRole']),
      source: ProfessionalAccessSource.values.firstWhere(
        (value) => value.name == json['source']?.toString(),
        orElse: () => ProfessionalAccessSource.cache,
      ),
    );
  }
}
