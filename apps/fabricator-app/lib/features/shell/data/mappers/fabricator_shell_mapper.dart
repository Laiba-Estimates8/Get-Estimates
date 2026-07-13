import 'package:app/features/shell/data/models/fabricator_shell_remote_model.dart';
import 'package:app/features/shell/domain/entities/fabricator_shell_snapshot.dart';

extension FabricatorShellRemoteModelMapper on FabricatorShellRemoteModel {
  FabricatorShellSnapshot toEntity() {
    if (currentUserId.isEmpty) {
      return const FabricatorShellSnapshot.signedOut();
    }
    return FabricatorShellSnapshot(
      availability: FabricatorShellAvailability.available,
      currentUserId: currentUserId,
      displayName: displayName.trim().isEmpty ? 'User' : displayName.trim(),
      profileImageUrl: profileImageUrl.trim(),
    );
  }
}
