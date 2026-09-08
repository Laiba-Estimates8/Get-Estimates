import 'package:app/core/fabricator/fabricator_account_state.dart';
import 'package:app/features/bid_projects/domain/entities/bid_project_models.dart';

bool isBidProjectsFabricatorRoleAllowed(Map<String, dynamic>? userData) {
  return isFabricatorRoleAllowed(userData);
}

FabricatorBidChatAccess resolveBidChatAccess({
  required String currentUserId,
  required String bidProjectId,
  required String vendorId,
  required String peerTitle,
  String homeownerId = '',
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
      homeownerId: '',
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
      homeownerId: homeownerId.trim(),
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
      homeownerId: homeownerId.trim(),
    );
  }

  return FabricatorBidChatAccess(
    availability: BidChatAvailability.available,
    currentUserId: normalizedCurrentUserId,
    bidProjectId: normalizedProjectId,
    vendorId: normalizedVendorId,
    peerTitle: normalizedPeerTitle,
    homeownerId: homeownerId.trim(),
  );
}
