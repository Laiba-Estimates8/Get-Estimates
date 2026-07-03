import 'package:app/core/router/app_router.dart';

const String kFabricatorRole = 'fabricator';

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
  final role = normalizedFabricatorRole(userData);
  return role == 'fabricator' ||
      role == 'admin' ||
      role == 'super_admin' ||
      role == 'support';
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
  return accountStatus == 'verification_pending' ||
      accountStatus == 'pending' ||
      verificationStatus == 'pending';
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

