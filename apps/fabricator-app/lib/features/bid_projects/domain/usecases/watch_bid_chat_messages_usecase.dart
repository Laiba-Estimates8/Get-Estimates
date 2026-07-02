import 'package:app/features/bid_projects/domain/entities/bid_project_models.dart';
import 'package:app/features/bid_projects/domain/repositories/bid_projects_repository.dart';

class WatchBidChatMessagesUseCase {
  const WatchBidChatMessagesUseCase(this._repository);

  final FabricatorBidProjectsRepositoryContract _repository;

  Stream<List<BidChatMessage>> call({
    required String bidProjectId,
    required String vendorId,
  }) {
    return _repository.watchBidChatMessages(
      bidProjectId: bidProjectId,
      vendorId: vendorId,
    );
  }
}
