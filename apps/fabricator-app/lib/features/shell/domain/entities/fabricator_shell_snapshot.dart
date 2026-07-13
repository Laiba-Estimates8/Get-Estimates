enum FabricatorShellAvailability { signedOut, available }

class FabricatorShellSnapshot {
  const FabricatorShellSnapshot({
    required this.availability,
    required this.currentUserId,
    required this.displayName,
    required this.profileImageUrl,
  });

  const FabricatorShellSnapshot.signedOut()
    : availability = FabricatorShellAvailability.signedOut,
      currentUserId = '',
      displayName = 'User',
      profileImageUrl = '';

  final FabricatorShellAvailability availability;
  final String currentUserId;
  final String displayName;
  final String profileImageUrl;
}
