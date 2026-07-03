import 'package:app/features/bid_projects/domain/entities/bid_project_models.dart';
import 'package:app/features/bid_projects/domain/repositories/bid_projects_repository.dart';

class LoadBidChatAccessUseCase {
  const LoadBidChatAccessUseCase(this._repository);

  final FabricatorBidProjectsRepositoryContract _repository;

  Future<FabricatorBidChatAccess> call({
    required String bidProjectId,
    required String vendorId,
    required String peerTitle,
  }) {
    return _repository.loadBidChatAccess(
      bidProjectId: bidProjectId,
      vendorId: vendorId,
      peerTitle: peerTitle,
    );
  }
}
