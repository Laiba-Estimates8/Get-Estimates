enum ProfessionalAccessPolicy {
  public,
  authenticatedOnly,
  profileView,
  verifiedOnly,
}

enum ProfessionalRole {
  fabricator,
  designer;

  String get backendKey =>
      this == ProfessionalRole.designer ? 'architect' : 'fabricator';

  String get label =>
      this == ProfessionalRole.designer ? 'Designer' : 'Fabricator';

  static ProfessionalRole? fromBackend(Object? value) {
    return switch (value?.toString().trim().toLowerCase()) {
      'architect' || 'designer' => ProfessionalRole.designer,
      'fabricator' => ProfessionalRole.fabricator,
      _ => null,
    };
  }
}

enum ProfessionalAccessSource { guest, cache, remote, unavailable }

enum ProfessionalVerificationStatus {
  notSubmitted,
  pending,
  rejected,
  approved,
  unknown,
}

enum ProfessionalAccessDecision {
  granted,
  loginRequired,
  roleSelectionRequired,
  profileCompletionRequired,
  verificationRequired,
  approvalPending,
  approvalRejected,
  temporarilyUnavailable,
}

class ProfessionalAccessSnapshot {
  const ProfessionalAccessSnapshot({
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

  const ProfessionalAccessSnapshot.guest()
    : uid = '',
      isAuthenticated = false,
      hasDesignerRole = false,
      fullName = '',
      city = '',
      verificationStatus = ProfessionalVerificationStatus.notSubmitted,
      availableRoles = const <ProfessionalRole>{},
      primaryRole = null,
      source = ProfessionalAccessSource.guest;

  final String uid;
  final bool isAuthenticated;
  final bool hasDesignerRole;
  final String fullName;
  final String city;
  final ProfessionalVerificationStatus verificationStatus;
  final Set<ProfessionalRole> availableRoles;
  final ProfessionalRole? primaryRole;
  final ProfessionalAccessSource source;

  bool hasRole(ProfessionalRole role) {
    if (availableRoles.contains(role)) return true;
    return role == ProfessionalRole.designer && hasDesignerRole;
  }

  bool get hasCompleteIdentity =>
      fullName.trim().isNotEmpty && city.trim().isNotEmpty;
}

class ProfessionalAccessResolution {
  const ProfessionalAccessResolution({
    required this.snapshot,
    required this.decision,
  });

  final ProfessionalAccessSnapshot snapshot;
  final ProfessionalAccessDecision decision;
}
