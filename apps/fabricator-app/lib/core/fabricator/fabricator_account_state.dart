import 'package:app/core/router/app_router.dart';

const String kFabricatorRole = 'fabricator';

String _normalizeRoleValue(String value) {
  return value.trim().toLowerCase().replaceAll(RegExp(r'[_\-\s]+'), '');
}

Iterable<String> normalizedUserRoles(Map<String, dynamic>? userData) sync* {
  final seen = <String>{};

  final primaryRole = (userData?['role'] ?? '').toString().trim();
  if (primaryRole.isNotEmpty) {
    final normalized = _normalizeRoleValue(primaryRole);
    if (normalized.isNotEmpty && seen.add(normalized)) {
      yield normalized;
    }
  }

  final roles = userData?['roles'];
  if (roles is List) {
    for (final role in roles) {
      final trimmed = role?.toString().trim() ?? '';
      if (trimmed.isEmpty) continue;
      final normalized = _normalizeRoleValue(trimmed);
      if (normalized.isEmpty || !seen.add(normalized)) continue;
      yield normalized;
    }
  }
}

bool userHasNormalizedRole(Map<String, dynamic>? userData, String role) {
  final normalizedTarget = _normalizeRoleValue(role);
  return normalizedUserRoles(userData).contains(normalizedTarget);
}

List<String> mergeStoredRolesForWrite(
  Map<String, dynamic>? existingData, {
  Iterable<String> addRoles = const <String>[],
}) {
  final merged = <String>[];
  final seen = <String>{};

  void addRole(String value, {bool canonicalizePublicRole = false}) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return;
    final normalized = _normalizeRoleValue(trimmed);
    if (normalized.isEmpty || !seen.add(normalized)) return;
    if (canonicalizePublicRole) {
      if (normalized == 'homeowner') {
        merged.add('homeOwner');
        return;
      }
      if (normalized == 'fabricator') {
        merged.add(kFabricatorRole);
        return;
      }
    }
    merged.add(trimmed);
  }

  final primaryRole = (existingData?['role'] ?? '').toString().trim();
  if (primaryRole.isNotEmpty) {
    addRole(primaryRole);
  }

  final roles = existingData?['roles'];
  if (roles is List) {
    for (final role in roles) {
      final trimmed = role?.toString().trim() ?? '';
      if (trimmed.isEmpty) continue;
      addRole(trimmed);
    }
  }

  for (final role in addRoles) {
    addRole(role, canonicalizePublicRole: true);
  }

  return merged;
}

String normalizedFabricatorRole(Map<String, dynamic>? userData) {
  return (userData?['role'] ?? '').toString().trim().toLowerCase();
}

String normalizedFabricatorAccountStatus(Map<String, dynamic>? userData) {
  return (userData?['accountStatus'] ?? '').toString().trim().toLowerCase();
}

String normalizedFabricatorVerificationStatus(Map<String, dynamic>? userData) {
  return (userData?['verificationStatus'] ?? '')
      .toString()
      .trim()
      .toLowerCase();
}

String normalizedFabricatorKycStatus(Map<String, dynamic>? fabricatorData) {
  return (fabricatorData?['kycStatus'] ?? '').toString().trim().toLowerCase();
}

String normalizedFabricatorVerificationDocStatus(
  Map<String, dynamic>? verificationData,
) {
  return (verificationData?['status'] ?? '').toString().trim().toLowerCase();
}

String normalizedFabricatorVerificationDocDecision(
  Map<String, dynamic>? verificationData,
) {
  return (verificationData?['verificationStatus'] ?? '')
      .toString()
      .trim()
      .toLowerCase();
}

bool isFabricatorApprovedLikeStatus(String value) {
  if (value.isEmpty) return false;
  return value == 'active' ||
      value == 'approved' ||
      value == 'approval_granted' ||
      value == 'verified';
}

bool isFabricatorRejectedLikeStatus(String value) {
  if (value.isEmpty) return false;
  return value == 'rejected' ||
      value == 'declined' ||
      value == 'verification_rejected' ||
      value == 'approval_rejected' ||
      value.contains('reject') ||
      value.contains('declin');
}

bool isFabricatorPendingLikeStatus(String value) {
  if (value.isEmpty) return false;
  if (value == 'not_submitted') return false;
  return value == 'verification_pending' ||
      value == 'pending' ||
      value == 'submitted' ||
      value == 'in_review' ||
      value == 'under_review' ||
      value == 'awaiting_approval' ||
      value == 'approval_pending' ||
      value == 'verification_submitted' ||
      value.contains('pending') ||
      value.contains('review') ||
      value.contains('submitted') ||
      value.contains('awaiting');
}

bool _authoritativeFabricatorRecordsRejected({
  Map<String, dynamic>? fabricatorData,
  Map<String, dynamic>? verificationData,
}) {
  return isFabricatorRejectedLikeStatus(
        normalizedFabricatorKycStatus(fabricatorData),
      ) ||
      isFabricatorRejectedLikeStatus(
        normalizedFabricatorVerificationDocStatus(verificationData),
      ) ||
      isFabricatorRejectedLikeStatus(
        normalizedFabricatorVerificationDocDecision(verificationData),
      );
}

bool _authoritativeFabricatorRecordsApproved({
  Map<String, dynamic>? fabricatorData,
  Map<String, dynamic>? verificationData,
}) {
  return isFabricatorApprovedLikeStatus(
        normalizedFabricatorKycStatus(fabricatorData),
      ) ||
      isFabricatorApprovedLikeStatus(
        normalizedFabricatorVerificationDocStatus(verificationData),
      ) ||
      isFabricatorApprovedLikeStatus(
        normalizedFabricatorVerificationDocDecision(verificationData),
      );
}

bool _authoritativeFabricatorRecordsPending({
  Map<String, dynamic>? fabricatorData,
  Map<String, dynamic>? verificationData,
}) {
  return isFabricatorPendingLikeStatus(
        normalizedFabricatorKycStatus(fabricatorData),
      ) ||
      isFabricatorPendingLikeStatus(
        normalizedFabricatorVerificationDocStatus(verificationData),
      ) ||
      isFabricatorPendingLikeStatus(
        normalizedFabricatorVerificationDocDecision(verificationData),
      );
}

Map<String, String> buildFabricatorUserStatusFields({
  Map<String, dynamic>? userData,
  Map<String, dynamic>? fabricatorData,
  Map<String, dynamic>? verificationData,
}) {
  if (_authoritativeFabricatorRecordsRejected(
    fabricatorData: fabricatorData,
    verificationData: verificationData,
  )) {
    return const <String, String>{
      'accountStatus': 'verification_rejected',
      'verificationStatus': 'rejected',
    };
  }

  if (_authoritativeFabricatorRecordsApproved(
    fabricatorData: fabricatorData,
    verificationData: verificationData,
  )) {
    return const <String, String>{
      'accountStatus': 'approved',
      'verificationStatus': 'approved',
    };
  }

  if (_authoritativeFabricatorRecordsPending(
    fabricatorData: fabricatorData,
    verificationData: verificationData,
  )) {
    return const <String, String>{
      'accountStatus': 'verification_pending',
      'verificationStatus': 'pending',
    };
  }

  final accountStatus = normalizedFabricatorAccountStatus(userData);
  final verificationStatus = normalizedFabricatorVerificationStatus(userData);

  if (isFabricatorRejectedLikeStatus(accountStatus) ||
      isFabricatorRejectedLikeStatus(verificationStatus)) {
    return const <String, String>{
      'accountStatus': 'verification_rejected',
      'verificationStatus': 'rejected',
    };
  }

  if (isFabricatorApprovedLikeStatus(accountStatus) ||
      isFabricatorApprovedLikeStatus(verificationStatus)) {
    return const <String, String>{
      'accountStatus': 'approved',
      'verificationStatus': 'approved',
    };
  }

  if (isFabricatorPendingLikeStatus(accountStatus) ||
      isFabricatorPendingLikeStatus(verificationStatus)) {
    return const <String, String>{
      'accountStatus': 'verification_pending',
      'verificationStatus': 'pending',
    };
  }

  return const <String, String>{
    'accountStatus': 'verification_required',
    'verificationStatus': 'not_submitted',
  };
}

bool isFabricatorRoleAllowed(Map<String, dynamic>? userData) {
  return userHasNormalizedRole(userData, 'fabricator') ||
      userHasNormalizedRole(userData, 'admin') ||
      userHasNormalizedRole(userData, 'super_admin') ||
      userHasNormalizedRole(userData, 'support');
}

bool isFabricatorApprovedUser(Map<String, dynamic>? userData) {
  return isFabricatorApprovedUserRecords(userData: userData);
}

bool isFabricatorApprovedUserRecords({
  Map<String, dynamic>? userData,
  Map<String, dynamic>? fabricatorData,
  Map<String, dynamic>? verificationData,
}) {
  if (!isFabricatorRoleAllowed(userData)) return false;
  final statuses = buildFabricatorUserStatusFields(
    userData: userData,
    fabricatorData: fabricatorData,
    verificationData: verificationData,
  );
  return statuses['verificationStatus'] == 'approved';
}

bool isFabricatorPendingApprovalUser(Map<String, dynamic>? userData) {
  return isFabricatorPendingApprovalUserRecords(userData: userData);
}

bool isFabricatorPendingApprovalUserRecords({
  Map<String, dynamic>? userData,
  Map<String, dynamic>? fabricatorData,
  Map<String, dynamic>? verificationData,
}) {
  if (!isFabricatorRoleAllowed(userData)) return false;
  final statuses = buildFabricatorUserStatusFields(
    userData: userData,
    fabricatorData: fabricatorData,
    verificationData: verificationData,
  );
  return statuses['verificationStatus'] == 'pending';
}

bool isFabricatorVerificationRequiredUser(Map<String, dynamic>? userData) {
  return isFabricatorVerificationRequiredUserRecords(userData: userData);
}

bool isFabricatorVerificationRequiredUserRecords({
  Map<String, dynamic>? userData,
  Map<String, dynamic>? fabricatorData,
  Map<String, dynamic>? verificationData,
}) {
  if (!isFabricatorRoleAllowed(userData)) return false;
  if (isFabricatorApprovedUserRecords(
        userData: userData,
        fabricatorData: fabricatorData,
        verificationData: verificationData,
      ) ||
      isFabricatorPendingApprovalUserRecords(
        userData: userData,
        fabricatorData: fabricatorData,
        verificationData: verificationData,
      ) ||
      isFabricatorRejectedUserRecords(
        userData: userData,
        fabricatorData: fabricatorData,
        verificationData: verificationData,
      )) {
    return false;
  }
  final statuses = buildFabricatorUserStatusFields(
    userData: userData,
    fabricatorData: fabricatorData,
    verificationData: verificationData,
  );
  return statuses['verificationStatus'] == 'not_submitted';
}

bool isFabricatorRejectedUserRecords({
  Map<String, dynamic>? userData,
  Map<String, dynamic>? fabricatorData,
  Map<String, dynamic>? verificationData,
}) {
  if (!isFabricatorRoleAllowed(userData)) return false;
  final statuses = buildFabricatorUserStatusFields(
    userData: userData,
    fabricatorData: fabricatorData,
    verificationData: verificationData,
  );
  return statuses['verificationStatus'] == 'rejected';
}

String routeForFabricatorUserState(Map<String, dynamic>? userData) {
  if (isFabricatorApprovedUser(userData)) {
    return AppRouter.fabricatorInterface;
  }
  if (isFabricatorPendingApprovalUser(userData)) {
    return AppRouter.fabricatorApprovalPending;
  }
  return AppRouter.fabricatorVerification;
}
