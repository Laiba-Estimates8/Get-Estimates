import 'package:app/features/bid_projects/domain/entities/bid_project_models.dart';

bool isBidProjectsFabricatorRoleAllowed(Map<String, dynamic>? userData) {
  final role = (userData?['role'] ?? '').toString().trim().toLowerCase();
  return role == 'fabricator' ||
      role == 'admin' ||
      role == 'super_admin' ||
      role == 'support';
}

FabricatorBidChatAccess resolveBidChatAccess({
  required String currentUserId,
  required String bidProjectId,
  required String vendorId,
  required String peerTitle,
  Map<String, dynamic>? userData,
}) {
  final normalizedProjectId = bidProjectId.trim();
  final normalizedVendorId = vendorId.trim();
  final normalizedPeerTitle = peerTitle.trim().isNotEmpty
      ? peerTitle.trim()
      : 'Chat';

  if (currentUserId.trim().isEmpty) {
    return const FabricatorBidChatAccess(
      availability: BidChatAvailability.requiresSignIn,
      currentUserId: '',
      bidProjectId: '',
      vendorId: '',
      peerTitle: 'Chat',
    );
  }

  final normalizedCurrentUserId = currentUserId.trim();

  if (normalizedProjectId.isEmpty || normalizedVendorId.isEmpty) {
    return FabricatorBidChatAccess(
      availability: BidChatAvailability.invalidRoute,
      currentUserId: normalizedCurrentUserId,
      bidProjectId: normalizedProjectId,
      vendorId: normalizedVendorId,
      peerTitle: normalizedPeerTitle,
    );
  }

  if (normalizedVendorId != normalizedCurrentUserId ||
      !isBidProjectsFabricatorRoleAllowed(userData)) {
    return FabricatorBidChatAccess(
      availability: BidChatAvailability.forbidden,
      currentUserId: normalizedCurrentUserId,
      bidProjectId: normalizedProjectId,
      vendorId: normalizedVendorId,
      peerTitle: normalizedPeerTitle,
    );
  }

  return FabricatorBidChatAccess(
    availability: BidChatAvailability.available,
    currentUserId: normalizedCurrentUserId,
    bidProjectId: normalizedProjectId,
    vendorId: normalizedVendorId,
    peerTitle: normalizedPeerTitle,
  );
}
