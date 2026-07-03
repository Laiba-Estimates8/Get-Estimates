enum FabricatorShellAvailability { signedOut, available }

class FabricatorShellSnapshot {
  const FabricatorShellSnapshot({
    required this.availability,
    required this.currentUserId,
    required this.displayName,
  });

  const FabricatorShellSnapshot.signedOut()
    : availability = FabricatorShellAvailability.signedOut,
      currentUserId = '',
      displayName = 'User';

  final FabricatorShellAvailability availability;
  final String currentUserId;
  final String displayName;
}
