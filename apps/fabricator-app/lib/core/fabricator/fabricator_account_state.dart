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

bool isFabricatorRoleAllowed(Map<String, dynamic>? userData) {
  return userHasNormalizedRole(userData, 'fabricator') ||
      userHasNormalizedRole(userData, 'admin') ||
      userHasNormalizedRole(userData, 'super_admin') ||
      userHasNormalizedRole(userData, 'support');
}

bool isFabricatorApprovedUser(Map<String, dynamic>? userData) {
  if (!isFabricatorRoleAllowed(userData)) return false;
  final accountStatus = normalizedFabricatorAccountStatus(userData);
  final verificationStatus = normalizedFabricatorVerificationStatus(userData);
  return accountStatus == 'active' ||
      accountStatus == 'approved' ||
      verificationStatus == 'approved';
}

bool isFabricatorPendingApprovalUser(Map<String, dynamic>? userData) {
  if (!isFabricatorRoleAllowed(userData)) return false;
  final accountStatus = normalizedFabricatorAccountStatus(userData);
  final verificationStatus = normalizedFabricatorVerificationStatus(userData);
  if (verificationStatus == 'not_submitted') {
    return false;
  }
  bool isPendingLike(String value) {
    if (value.isEmpty) return false;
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

  return isPendingLike(accountStatus) || isPendingLike(verificationStatus);
}

bool isFabricatorVerificationRequiredUser(Map<String, dynamic>? userData) {
  if (!isFabricatorRoleAllowed(userData)) return false;
  if (isFabricatorApprovedUser(userData) ||
      isFabricatorPendingApprovalUser(userData)) {
    return false;
  }
  final accountStatus = normalizedFabricatorAccountStatus(userData);
  final verificationStatus = normalizedFabricatorVerificationStatus(userData);
  return accountStatus.isEmpty ||
      accountStatus == 'verification_required' ||
      verificationStatus.isEmpty ||
      verificationStatus == 'not_submitted';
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
