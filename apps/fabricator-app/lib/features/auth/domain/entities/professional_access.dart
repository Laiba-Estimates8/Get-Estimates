enum ProfessionalAccessPolicy {
  public,
  authenticatedOnly,
  profileView,
  verifiedOnly,
}

enum ProfessionalVerificationStatus {
  notSubmitted,
  pending,
  rejected,
  approved,
}

enum ProfessionalAccessDecision {
  granted,
  loginRequired,
  roleSelectionRequired,
  profileCompletionRequired,
  verificationRequired,
  approvalPending,
  approvalRejected,
}

class ProfessionalAccessSnapshot {
  const ProfessionalAccessSnapshot({
    required this.uid,
    required this.isAuthenticated,
    required this.hasDesignerRole,
    required this.fullName,
    required this.city,
    required this.verificationStatus,
  });

  const ProfessionalAccessSnapshot.guest()
    : uid = '',
      isAuthenticated = false,
      hasDesignerRole = false,
      fullName = '',
      city = '',
      verificationStatus = ProfessionalVerificationStatus.notSubmitted;

  final String uid;
  final bool isAuthenticated;
  final bool hasDesignerRole;
  final String fullName;
  final String city;
  final ProfessionalVerificationStatus verificationStatus;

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
